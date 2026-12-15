#!/bin/sh
# Exercise the actual bridge shaders on synthetic data, comparing arithmetic, shading groups or gather loop unrolling.
# Time gather and shading separately. Check the points and the packed light image separately.
set -eu
cd "$(dirname "$0")/../../.."
case "${1:-gather}" in
    gather|shade|both|groups|unroll) export AMBIENT_TEST="${1:-gather}" ;;
    cache|cache-fast|cached-groups|cached-pairs) export AMBIENT_TEST="$1" ;;
    *) echo "usage: $0 [gather|shade|both|groups|unroll|cache|cache-fast|cached-groups|cached-pairs]" >&2; exit 1 ;;
esac
mkdir -p target/metal
{
    case "$AMBIENT_TEST" in cache*) echo '#define BALANCED 1' ;; esac
    echo '#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <math.h>'
    sed -n '/^static const char \*AMBIENT_SOURCE =/,/^static id<MTLComputePipelineState> ambient_pipeline/{
        /^static id<MTLComputePipelineState>/!p
    }' tools/macos/metal-bridge.sh
    cat <<'OBJC'
#if BALANCED
enum { W = 1120, H = 624 };
#else
enum { W = 1280, H = 720 };
#endif
enum { POINT_FLOATS = 160*90*12, CELLS = 64*36, SAMPLES = 21, COPIES = 4 };

static int compare(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

static double finish(id<MTLCommandBuffer> cmd) {
    [cmd commit];
    [cmd waitUntilCompleted];
    if (cmd.status != MTLCommandBufferStatusCompleted) {
        NSLog(@"Command failed %@", cmd.error);
        exit(1);
    }
    return (cmd.GPUEndTime - cmd.GPUStartTime) * 1e6;
}

static id<MTLTexture> texture(id<MTLDevice> dev, MTLPixelFormat fmt) {
    MTLTextureDescriptor *td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:fmt
        width:W height:H mipmapped:NO];
    td.storageMode = MTLStorageModeShared;
    td.usage = MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite;
    return [dev newTextureWithDescriptor:td];
}

int main(void) {
    @autoreleasepool {
        id<MTLDevice> dev = MTLCreateSystemDefaultDevice();
        id<MTLCommandQueue> queue = [dev newCommandQueue];
        id<MTLComputePipelineState> gather[2], raise[2];
        const char *test = getenv("AMBIENT_TEST");
        BOOL groups = strcmp(test, "groups") == 0;
        BOOL unroll = strcmp(test, "unroll") == 0;
        BOOL tiled = strcmp(test, "cache-fast") == 0;
        BOOL wide = strcmp(test, "cached-groups") == 0;
        BOOL pairs = strcmp(test, "cached-pairs") == 0;
        BOOL cache = tiled || wide || pairs || strcmp(test, "cache") == 0;
        if (cache) printf("%s %dx%d on %s, %d interleaved pairs per scene\n", test, W, H, dev.name.UTF8String, SAMPLES);
        else if (unroll) puts("Testing compiler default vs six-way gather unrolling with both reciprocal paths enabled");
        else if (groups) puts("Testing 8x8 vs 32x32 shading with both reciprocal paths enabled");
        else printf("Testing %s against original arithmetic\n", test);
        for (int mode = 0; mode < 2; mode++) {
            NSError *err = nil;
            MTLCompileOptions *co = [MTLCompileOptions new];
            co.mathMode = MTLMathModeSafe;
            if (mode || groups || unroll || cache) co.preprocessorMacros = @{
                @"AMBIENT_DEPTH_CACHE": @(cache && (wide || pairs || mode) ? 1 : 0),
                @"AMBIENT_SHADE_UNROLL": @(pairs && mode ? 1 : 0),
                @"AMBIENT_UNROLL": @(cache || (unroll && mode) ? 1 : 0),
                @"AMBIENT_RECIP": @(strcmp(test, "shade") != 0 ? 1 : 0),
                @"AMBIENT_SHADE": @(strcmp(test, "gather") != 0 ? 1 : 0)
            };
            if (tiled) {
                NSMutableDictionary *macros = [co.preprocessorMacros mutableCopy];
                macros[@"AMBIENT_FAST"] = @1;
                co.preprocessorMacros = macros;
            }
            id<MTLLibrary> lib = [dev newLibraryWithSource:@(AMBIENT_SOURCE) options:co error:&err];
            if (!lib) { NSLog(@"Library failed %@", err); return 1; }
            gather[mode] = [dev newComputePipelineStateWithFunction:[lib newFunctionWithName:@"ambient_gather"] error:&err];
            raise[mode] = [dev newComputePipelineStateWithFunction:[lib newFunctionWithName:@"ambient_raise"] error:&err];
            if (!gather[mode] || !raise[mode]) { NSLog(@"Pipeline failed %@", err); return 1; }
        }
        if ((groups || cache) && (raise[1].maxTotalThreadsPerThreadgroup < (wide ? 768 : 1024) ||
                                 (cache && raise[0].maxTotalThreadsPerThreadgroup < 1024))) {
            fprintf(stderr, "32x32 exceeds the shading pipeline limit on this device\n");
            return 4;
        }
        id<MTLBuffer> cells = [dev newBufferWithLength:(2*CELLS+2)*16 options:MTLResourceStorageModeShared];
        id<MTLBuffer> points = [dev newBufferWithLength:POINT_FLOATS*4 options:MTLResourceStorageModeShared];
        id<MTLBuffer> samples = [dev newBufferWithLength:160*90*sizeof(float) options:MTLResourceStorageModeShared];
        if (!samples) return 1;
        id<MTLTexture> depth = texture(dev, MTLPixelFormatR32Float);
        id<MTLTexture> light = texture(dev, MTLPixelFormatR32Uint);
        if (!cells || !points || !depth || !light || !queue) return 1;
        // AmbientSet, with integer image dimensions in words 7 and 8.
        float s[29] = {1, 1, 0.6f, 0.1f, 0.58f, [16]=0.2f, 1.2f, 0.2f, 2.5f};
        memcpy(s+7, (uint32_t[]){W, H}, 8);
        static float z[W*H], reference[POINT_FLOATS];
        static uint32_t image[2][W*H];
        float *data = cells.contents;
        for (int scene = 0; scene < 4; scene++) {
            // A near plane, discontinuous depths with sky, sparse lights and closely spaced ridges.
            for (int i = 0; i < W*H; i++)
                z[i] = scene == 3 ? 0.1f / (2 + (i%W)/800.0f + ((i%W)/18%2)*0.17f + ((i/W)/30%2)*0.23f)
                     : scene == 0 ? 0.1f : (i%9 ? 0.1f / (1+i%71) : 0);
            [depth replaceRegion:MTLRegionMake2D(0,0,W,H) mipmapLevel:0 withBytes:z bytesPerRow:W*4];
            for (int i = 0; i < CELLS; i++) {
                for (int j = 0; j < 3; j++) {
                    float v = ((i*7919+j*193)%509)/127.0f;
                    data[i*4+j] = scene == 2 ? (i%97 ? 0 : v*5) : v;
                }
                float *p = data+(CELLS+1+i)*4;
                p[2] = scene == 0 ? 1 : 0.25f+(i%41);
                p[3] = p[2]*p[2];
                p[0] = p[2]*(i%64-32)/32;
                p[1] = p[2]*(18-i/64)/32;
            }
            double times[2][SAMPLES], shade[2][SAMPLES], maxError = 0;
            for (int j = -1; j < SAMPLES; j++) for (int k = 0; k < 2; k++) @autoreleasepool {
                int m = (k+j+1)%2;
                // An unwritten point must fail the finite-value check, even on the second dispatch.
                if (j < 0) memset(points.contents, 0xff, points.length);
                id<MTLCommandBuffer> cmd = [queue commandBuffer];
                id<MTLComputeCommandEncoder> e = [cmd computeCommandEncoder];
                [e setComputePipelineState:gather[m]];
                [e setBuffer:cells offset:0 atIndex:0];
                [e setBuffer:points offset:0 atIndex:1];
                [e setBytes:s length:sizeof s atIndex:2];
                [e setTexture:depth atIndex:1];
                BOOL cached = cache && (wide || pairs || m);
                if (cached) {
                    if (j < 0) memset(samples.contents, 0xff, samples.length);
                    [e setBuffer:samples offset:0 atIndex:3];
                }
                for (int n = 0; n < COPIES; n++)
                    [e dispatchThreadgroups:MTLSizeMake(20,45,1) threadsPerThreadgroup:MTLSizeMake(8,2,1)];
                [e endEncoding];
                double elapsed = finish(cmd) / COPIES;
                if (j >= 0) { times[m][j] = elapsed; }
                else {
                    if (cached) for (int i = 0; i < 160*90; i++) {
                        if (!isfinite(((float *)samples.contents)[i])) {
                            fprintf(stderr, "invalid cached depth at %d\n", i);
                            return 2;
                        }
                    }
                    // Different initial pixels expose uncovered edges in either dispatch.
                    memset(image[m], m ? 0xff : 0, sizeof image[m]);
                    [light replaceRegion:MTLRegionMake2D(0,0,W,H) mipmapLevel:0 withBytes:image[m] bytesPerRow:W*4];
                    float *actual = points.contents;
                    if (!m) memcpy(reference, actual, sizeof reference);
                    for (int i = 0; i < POINT_FLOATS; i++) {
                        if (!isfinite(actual[i])) return 2;
                        maxError = fmax(maxError, fabs(actual[i] - reference[i]));
                    }
                }
                cmd = [queue commandBuffer];
                e = [cmd computeCommandEncoder];
                [e setComputePipelineState:raise[m]];
                [e setBuffer:cells offset:0 atIndex:0];
                [e setBuffer:points offset:0 atIndex:1];
                [e setBytes:s length:sizeof s atIndex:2];
                [e setTexture:light atIndex:0];
                [e setTexture:depth atIndex:1];
                if (cached) [e setBuffer:samples offset:0 atIndex:3];
                int side = cache || (groups && m) ? 32 : 8;
                int x = wide && m ? 16 : side, y = wide && m ? 48 : side;
                [e dispatchThreadgroups:MTLSizeMake((W+x-1)/x,(H+y-1)/y,1)
                    threadsPerThreadgroup:MTLSizeMake(x,y,1)];
                [e endEncoding];
                double us = finish(cmd);
                if (j >= 0) { shade[m][j] = us; continue; }
                [light getBytes:image[m] bytesPerRow:W*4 fromRegion:MTLRegionMake2D(0,0,W,H) mipmapLevel:0];
            }
            // Decode the shared exponent and bound each component in units of
            // the coarser RGB9E5 step, including near exponent transitions.
            double maxSteps = 0;
            int changed = 0, lit = 0;
            for (int i = 0; i < W*H; i++) {
                changed += image[0][i] != image[1][i];
                lit += image[0][i] != 0;
                if (image[0][i] == image[1][i]) continue;
                uint32_t a = image[0][i], b = image[1][i];
                int ea = a >> 27, eb = b >> 27, exponent = ea > eb ? ea : eb;
                for (int shift = 0; shift < 27; shift += 9) {
                    double x = ldexp((a >> shift) & 511, ea - exponent);
                    double y = ldexp((b >> shift) & 511, eb - exponent);
                    maxSteps = fmax(maxSteps, fabs(x-y));
                }
            }
            for (int m = 0; m < 2; m++) qsort(times[m], SAMPLES, sizeof(double), compare);
            for (int m = 0; m < 2; m++) qsort(shade[m], SAMPLES, sizeof(double), compare);
            printf("shade median %.1f -> %.1f us  ", shade[0][SAMPLES/2], shade[1][SAMPLES/2]);
            printf("scene %d  gather median %.1f -> %.1f us  max point error %.8g  changed RGB9E5 %d/%d  max steps %g\n",
                   scene, times[0][SAMPLES/2], times[1][SAMPLES/2], maxError, changed, W*H, maxSteps);
            if ((groups || unroll || cache) && (changed || maxError != 0)) return 3;
            if (!lit || maxSteps > 1 || maxError > 1e-4 || changed > W*H/1000) return 3;
        }
    }
    return 0;
}
OBJC
} | /usr/bin/clang -O2 -fobjc-arc -x objective-c - -framework Metal -framework Foundation -o target/metal/ambient-test
target/metal/ambient-test

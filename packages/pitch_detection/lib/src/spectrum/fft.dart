import 'dart:math' as math;
import 'dart:typed_data';

// In-place radix-2 FFT; the length must be a power of two.
abstract final class Fft {
  static void transform(Float64List re, Float64List im) {
    final n = re.length;
    for (var i = 1, j = 0; i < n; i++) {
      var bit = n >> 1;
      for (; j & bit != 0; bit >>= 1) {
        j ^= bit;
      }
      j ^= bit;
      if (i < j) {
        final tr = re[i];
        re[i] = re[j];
        re[j] = tr;
        final ti = im[i];
        im[i] = im[j];
        im[j] = ti;
      }
    }
    for (var size = 2; size <= n; size <<= 1) {
      final angle = -2 * math.pi / size;
      final wr = math.cos(angle);
      final wi = math.sin(angle);
      for (var start = 0; start < n; start += size) {
        var cr = 1.0;
        var ci = 0.0;
        for (var k = 0; k < size >> 1; k++) {
          final a = start + k;
          final b = a + (size >> 1);
          final xr = re[b] * cr - im[b] * ci;
          final xi = re[b] * ci + im[b] * cr;
          re[b] = re[a] - xr;
          im[b] = im[a] - xi;
          re[a] += xr;
          im[a] += xi;
          final next = cr * wr - ci * wi;
          ci = cr * wi + ci * wr;
          cr = next;
        }
      }
    }
  }

  // The magnitudes of the first half of the spectrum of `samples`, Hann
  // windowed and zero padded to the next power of two, times `pad` (a finer
  // grid between the same peaks).
  static Float64List magnitudes(Float64List samples, {int pad = 1}) {
    var n = 1;
    while (n < samples.length) {
      n <<= 1;
    }
    n *= pad;
    final re = Float64List(n);
    final im = Float64List(n);
    final last = samples.length - 1;
    for (var i = 0; i < samples.length; i++) {
      final hann = 0.5 - 0.5 * math.cos(2 * math.pi * i / math.max(1, last));
      re[i] = samples[i] * hann;
    }
    transform(re, im);
    final out = Float64List(n ~/ 2);
    for (var k = 0; k < out.length; k++) {
      out[k] = math.sqrt(re[k] * re[k] + im[k] * im[k]);
    }
    return out;
  }
}

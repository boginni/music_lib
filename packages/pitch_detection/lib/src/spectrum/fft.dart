import 'dart:math' as math;
import 'dart:typed_data';

/// In-place radix-2 FFT; the length must be a power of two.
void transformFft(Float64List re, Float64List im) {
  final length = re.length;

  for (var i = 1, swapIndex = 0; i < length; i++) {
    var bit = length >> 1;

    for (; swapIndex & bit != 0; bit >>= 1) {
      swapIndex ^= bit;
    }

    swapIndex ^= bit;

    if (i < swapIndex) {
      final tr = re[i];

      re[i] = re[swapIndex];

      re[swapIndex] = tr;

      final ti = im[i];

      im[i] = im[swapIndex];

      im[swapIndex] = ti;
    }
  }

  for (var size = 2; size <= length; size <<= 1) {
    final angle = -2 * math.pi / size;
    final wr = math.cos(angle);

    final wi = math.sin(angle);

    for (var start = 0; start < length; start += size) {
      var cr = 1.0;

      var ci = 0.0;

      for (var offset = 0; offset < size >> 1; offset++) {
        final evenIndex = start + offset;
        final oddIndex = evenIndex + (size >> 1);
        final xr = re[oddIndex] * cr - im[oddIndex] * ci;
        final xi = re[oddIndex] * ci + im[oddIndex] * cr;

        re[oddIndex] = re[evenIndex] - xr;
        im[oddIndex] = im[evenIndex] - xi;
        re[evenIndex] += xr;
        im[evenIndex] += xi;

        final nextReal = cr * wr - ci * wi;

        ci = cr * wi + ci * wr;
        cr = nextReal;
      }
    }
  }
}

/// The magnitudes of the first half of the spectrum of `samples`, Hann
/// windowed and zero padded to the next power of two, times `pad` (a finer
/// grid between the same peaks).
Float64List fftMagnitudes(Float64List samples, {int pad = 1}) {
  var length = 1;

  while (length < samples.length) {
    length <<= 1;
  }

  length *= pad;

  final re = Float64List(length);

  final im = Float64List(length);
  final lastIndex = samples.length - 1;

  for (var i = 0; i < samples.length; i++) {
    final hann = 0.5 - 0.5 * math.cos(2 * math.pi * i / math.max(1, lastIndex));

    re[i] = samples[i] * hann;
  }

  transformFft(re, im);

  final halfSpectrum = Float64List(length ~/ 2);

  for (var bin = 0; bin < halfSpectrum.length; bin++) {
    halfSpectrum[bin] = math.sqrt(re[bin] * re[bin] + im[bin] * im[bin]);
  }

  return halfSpectrum;
}

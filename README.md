<p align="center"><img src="docs/poster.png" alt="QMAppImgIO_TGA" width="100%"></p>

# QMAppImgIO_TGA

A self-contained **Targa (TGA) reader and writer** for Delphi.

* **No dependencies** besides the Delphi RTL (`System.SysUtils`, `System.Classes`) and `QM_BaseType`:
  no DLL, no C runtime.
* Reads **color-mapped, true-color and grayscale** images, **uncompressed and RLE**.
* Writes **true-color, indexed (palette) and grayscale** images, with optional **RLE**.
* Understands the TGA origin flags (top/bottom, left/right), 15/16-bit 5-5-5 pixels,
  and the TGA 2.0 footer and extension area (gamma, alpha attributes type).
* Load and save **from memory or from files** (ANSI and wide file names).
* Output is always simple 8-bit data: `RGB`, `RGBA`, `GRAY` or `GRAYA`.

---

## Contents

- [Pixel formats](#pixel-formats)
- [What Load returns](#what-load-returns)
- [What Save writes](#what-save-writes)
- [Quick start (Delphi)](#quick-start-delphi)
- [API overview](#api-overview)
- [Error codes](#error-codes)
- [Supported / unsupported TGA features](#supported--unsupported-tga-features)
- [Installation](#installation)
- [License](#license)

---

## Pixel formats

| Constant | Value | Pixel record | Bytes |
|---|---:|---|---:|
| `QMAPPIMGIO_TGA_FORMAT_RGB_U8`   | 1 | `QM_RGB_U8`   | 3 |
| `QMAPPIMGIO_TGA_FORMAT_RGBA_U8`  | 2 | `QM_RGBA_U8`  | 4 |
| `QMAPPIMGIO_TGA_FORMAT_GRAY_U8`  | 3 | `QM_GRAY_U8`  | 1 |
| `QMAPPIMGIO_TGA_FORMAT_GRAYA_U8` | 4 | `QM_GRAYA_U8` | 2 (gray, alpha) |

Rows are stored top-down in memory, whatever the origin of the file was.
`QMAppImgIO_TGA_PixFmt_GetPixelSize` returns the size of a pixel in bytes.

---

## What Load returns

**Load picks the in-memory format from the file:**

| Source | Output |
|---|---|
| grayscale, 8 bit | `GRAY_U8` |
| grayscale, 16 bit (gray + alpha) | `GRAYA_U8` |
| true-color 15 / 24 bit | `RGB_U8` |
| true-color 32 bit | `RGBA_U8` |
| true-color 16 bit | `RGBA_U8` if the descriptor declares alpha bits (1 alpha bit), else `RGB_U8` |
| color-mapped, 24-bit palette | `RGB_U8` |
| color-mapped, 32-bit palette | `RGBA_U8` |
| color-mapped, 16-bit palette | `RGBA_U8` if the descriptor declares alpha bits, else `RGB_U8` |

Details:

* 15 / 16-bit pixels (5-5-5) are expanded to 8 bits per channel with rounding.
  A 1-bit alpha becomes 0 or 255.
* Color-mapped images are expanded through the color map (including a non-zero first-entry index).
  An index outside the map is `ERROR_INVALID_FILE`.
* The image is **normalized**: the bottom-left / right-to-left origin flags are applied, so the
  result is always top-to-bottom, left-to-right. The original flags are reported in `INFO`.
* RLE data is decoded; a file whose pixel data is shorter than the header announces is rejected
  (`ERROR_INVALID_FILE`) instead of being half loaded.
* If the file has a TGA 2.0 footer (`TRUEVISION-XFILE`), the extension area is read for the
  gamma and the *attributes type* (alpha meaning). The footer and extension area are never mistaken
  for pixel data.

`QMAPPIMGIO_TGA_INFO` (optional, may be `nil`) reports what the file said:

| Field | Meaning |
|---|---|
| `ImageType`, `PixelDepth`, `ColorMapEntryBits` | header values |
| `IsIndexed`, `IsGrayscale`, `IsRLE` | image kind |
| `TopToBottom`, `RightToLeft`, `AlphaBitsDescriptor` | descriptor byte |
| `SourceBitsPerChannel` | 5 for 15 / 16-bit color, otherwise 8 |
| `HasExtension`, `AttributesType`, `GammaNumerator`, `GammaDenominator` | TGA 2.0 extension area |
| `HasAlphaChannel` | the output has an alpha channel |
| `AlphaDeclared` | the file declares its alpha as meaningful (attributes type 3 or 4, or alpha bits in the descriptor when there is no extension) |
| `AlphaIsPremultiplied` | attributes type 4 |
| `AlphaAllZero`, `AlphaAllOpaque` | the whole alpha channel is 0 / 255 (many files store a useless alpha) |

Nothing is converted behind your back: alpha is never premultiplied or un-premultiplied, and
gamma is only reported.

---

## What Save writes

Any of the four formats can be saved (`QMAppImgIO_TGA_SaveOptions_Init` fills the defaults;
a `nil` options pointer means defaults). Width and height must be at most 65535.

| Option | Meaning |
|---|---|
| `ColorType` | `AUTO` (gray formats -> gray, others -> true-color), `TRUECOLOR`, `INDEXED`, `GRAY` |
| `BitDepth` | `AUTO`, 8, 16, 24 or 32 (which ones are valid depends on `ColorType`, see below) |
| `AlphaMode` | `AUTO` (alpha if the image has it and the file type can hold it), `DISABLE`, `ENABLE` |
| `Compress` | RLE compression (image types 9 / 10 / 11). Runs never cross a scanline |
| `TopDown` | top-left origin. Default: bottom-left origin (rows written bottom first) |
| `AlphaPremultiplied` | only labels the alpha as premultiplied (attributes type 4); requires alpha |
| `WriteExtension` | write the TGA 2.0 footer and extension area (also written automatically when a gamma is set or `AlphaPremultiplied` is on) |
| `GammaNumerator`, `GammaDenominator` | gamma ratio for the extension area (0 / 0 = none, both at most 65535) |
| `LumaMode` | RGB -> gray weights: `REC601` (default) or `REC709` |
| `Reserved` | must be 0 |

What each color type writes:

| `ColorType` | `BitDepth` | Result |
|---|---|---|
| `TRUECOLOR` | `AUTO` = 32 with alpha, 24 without; or 16 / 24 / 32 | 24-bit BGR, 32-bit BGRA, or 16-bit 5-5-5 with a 1-bit alpha (alpha >= 128 -> 1). 24-bit with alpha is `ERROR_UNSUPPORTED` |
| `INDEXED` | 8 (default) | 8-bit indices into a 24-bit palette (or 32-bit with alpha). The palette is built from the colors of the image in order of first appearance. **No quantization**: more than 256 distinct colors is `ERROR_TOO_MANY_COLORS` |
| `GRAY` | `AUTO` = 16 with alpha, 8 without; or 8 / 16 | 8-bit gray, or 16-bit gray + alpha. RGB sources are converted with the luma weights of `LumaMode` |

Save in two steps (`SaveToMemory_GetSize`, then `SaveToMemory`) or straight to a file.
The image is encoded completely before the file is created, so a failed Save never leaves a
partial file behind.

---

## Quick start (Delphi)

```pascal
uses
    QM_BaseType, QMAppImgIO_TGA;

var
    Img     : PQMAPPIMGIO_TGA_IMAGE;
    Info    : QMAPPIMGIO_TGA_INFO;
    Desc    : QMAPPIMGIO_TGA_DESC;
    Opt     : QMAPPIMGIO_TGA_SAVE_OPTIONS;
    Pixels  : array of Byte;
    R       : QM_RESULT;
begin
    Img := QM_NULL;

    { load: the format is chosen from the file }
    R := QMAppImgIO_TGA_Image_Create_LoadFromFile_W(
             @Img, PQM_WCHAR(PWideChar(FileName)), @Info);

    if (R < 0) then
        Exit;

    QMAppImgIO_TGA_Image_Desc_Get(Img, @Desc);

    { copy all pixels out: Width * Height * pixel size bytes }
    SetLength(Pixels, Desc.Width * Desc.Height * QMAppImgIO_TGA_PixFmt_GetPixelSize(Desc.Format));
    QMAppImgIO_TGA_Image_PixelsData_Get(Img, 0, 0, @Pixels[0]);

    { save it again: RLE compressed }
    QMAppImgIO_TGA_SaveOptions_Init(@Opt);
    Opt.Compress := QM_TRUE;
    R := QMAppImgIO_TGA_Image_SaveToFile_W(Img, @Opt, PQM_WCHAR(PWideChar(OutName)));

    QMAppImgIO_TGA_Image_Release(Img);
end;
```

Creating an image yourself, saved as a palette image:

```pascal
Desc.Width  := 640;
Desc.Height := 480;
Desc.Format := QMAPPIMGIO_TGA_FORMAT_RGB_U8;

QMAppImgIO_TGA_Image_Create(@Img, @Desc);                    { zero-initialised }
QMAppImgIO_TGA_Image_PixelsData_Set(Img, 0, 0, @MyPixels[0]); { start pixel 0, 0 = all }

QMAppImgIO_TGA_SaveOptions_Init(@Opt);
Opt.ColorType := QMAPPIMGIO_TGA_COLORTYPE_INDEXED;
R := QMAppImgIO_TGA_Image_SaveToFile_W(Img, @Opt, PQM_WCHAR(PWideChar(OutName)));
{ R = QMAPPIMGIO_TGA_ERROR_TOO_MANY_COLORS when the image has more than 256 colors }

QMAppImgIO_TGA_Image_Release(Img);
```

---

## API overview

All functions return `QM_RESULT` (0 = success, errors are negative) unless noted.
`_A` = ANSI file name, `_W` = wide file name.

| Group | Functions |
|---|---|
| Image object | `Image_Create`, `Image_Release` (procedure), `Image_Desc_Get`, `Image_PixelsData_Get`, `Image_PixelsData_Set`, `PixFmt_GetPixelSize` |
| Load | `Image_Create_LoadFromMemory`, `Image_Create_LoadFromFile_A`, `Image_Create_LoadFromFile_W` |
| Save | `SaveOptions_Init`, `Image_SaveToMemory_GetSize`, `Image_SaveToMemory`, `Image_SaveToFile_A`, `Image_SaveToFile_W` |

(every name is prefixed `QMAppImgIO_TGA_`)

Notes:

* The information about the file comes **with Load** (`p_Out_Info`); there is no separate info call.
* `Image_PixelsData_Get / _Set` copy `PixelsCount` pixels starting at `StartPixel`
  (`PixelsCount = 0` means "up to the end").
* On failure `pp_Out_Image^` is left untouched.
* A `nil` image or buffer pointer returns `ERROR_NULL_POINTER`.
* `Image_Release(nil)` is allowed.

---

## Error codes

| Constant | Value | Meaning |
|---|---:|---|
| `QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT` | -1 | bad argument or option |
| `QMAPPIMGIO_TGA_ERROR_INVALID_FILE` | -2 | corrupt, truncated, or not a (supported) TGA |
| `QMAPPIMGIO_TGA_ERROR_UNSUPPORTED` | -3 | valid TGA outside the supported scope, or an option combination TGA cannot hold |
| `QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY` | -4 | |
| `QMAPPIMGIO_TGA_ERROR_BUFFER_TOO_SMALL` | -5 | |
| `QMAPPIMGIO_TGA_ERROR_IO` | -6 | file could not be opened / read / written |
| `QMAPPIMGIO_TGA_ERROR_OVERFLOW` | -7 | size does not fit (e.g. width or height above 65535 on Save) |
| `QMAPPIMGIO_TGA_ERROR_TOO_MANY_COLORS` | -8 | indexed Save of an image with more than 256 colors |
| `QMAPPIMGIO_TGA_ERROR_ZERO_SIZE` | -9 | zero width or height |
| `QMAPPIMGIO_TGA_ERROR_NULL_POINTER` | -100 | |
| `QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE` | -101 | |

---

## Supported / unsupported TGA features

**Supported**

* Image types 1 / 9 (color-mapped), 2 / 10 (true-color), 3 / 11 (grayscale); 9 / 10 / 11 are RLE
* Color-mapped: 8-bit indices (and 15 / 16-bit indices), color map entries of 15, 16, 24 or 32 bits,
  first-entry offset
* True-color: 15, 16, 24 and 32 bits per pixel
* Grayscale: 8 bits, and 16 bits (gray + alpha)
* Origin flags (top / bottom, left / right)
* Image ID field (skipped), TGA 2.0 footer and extension area (gamma, attributes type)

**Not supported**

* Image types 32 / 33 (Huffman / delta, `ERROR_UNSUPPORTED`) and any other unknown image type
  (`ERROR_INVALID_FILE`)
* Interleaved data (descriptor bits 6-7), `ERROR_UNSUPPORTED`
* Color maps in a layout other than the ones listed above
* Writing an image with more than 256 colors as indexed (no quantization is done), images larger than
  65535 pixels in either direction, other bit depths than the ones in the tables above

A corrupt file returns an error; the loader checks the header, the color map and the size of the
pixel data against the file size before decoding.

---

## Installation

Add these units to your project:

| File | |
|---|---|
| `QMAppImgIO_TGA.pas` | this library |
| [`QM_BaseType.pas`](https://github.com/Qadiany3D/QM3D_Delphi/blob/main/Sources/QM3D/QM_BaseType/QM_BaseType.pas) | base types (primitive types and the `QM_GRAY / GRAYA / RGB / RGBA` pixel records) |

The units use unit scope names (`System.SysUtils`, `System.Classes`), so Delphi XE2 or newer is required.
All routines use the `stdcall` calling convention.

---

## License

This project is licensed under the Apache License 2.0.
See the [LICENSE](LICENSE) file for details.

Author: Mohammad Qadiany

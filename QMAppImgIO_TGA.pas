(*************************************************************)
(*                                                           *)
(*           *** BesmeAllaheArrahmaneArraheam ***            *)
(*                                                           *)
(*  QMAppImgIO_TGA          ( Delphi Unit    )               *)
(*  Part Of QMApp           ( QMApplications )               *)
(*                                                           *)
(*  File    : QMAppImgIO_TGA.pas                             *)
(*  Email   : qadianymohammad@gmail.com                      *)
(*  GitHub  : https://github.com/Qadiany3D                   *)
(*  Author  : Mohammad_Qadiany (1405)                        *)
(*                                                           *)
(*  Development Note:                                        *)
(*  Architecture, design, and technical specifications by    *)
(*  Mohammad Qadiany. Implementation developed primarily     *)
(*  with AI assistance, under the author's direction and     *)
(*  technical supervision.                                   *)
(*                                                           *)
(*  Version :                                                *)
(*                                                           *)
(*      1405_09_18__17_36 ( First Version                  ) *)
(*                                                           *)
(*************************************************************)

unit QMAppImgIO_TGA;

interface

uses
    System.SysUtils,
    System.Classes,
    QM_BaseType;

(*===========================================================*)
(* Error codes (all negative; QM_OK = 0)                     *)
(*===========================================================*)

const

    QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT           = -1;       (* nil / out-of-range argument or option value *)
    QMAPPIMGIO_TGA_ERROR_INVALID_FILE               = -2;       (* corrupt / truncated / inconsistent TGA data *)
    QMAPPIMGIO_TGA_ERROR_UNSUPPORTED                = -3;       (* valid request, but format / combination unsupported *)
    QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY              = -4;
    QMAPPIMGIO_TGA_ERROR_BUFFER_TOO_SMALL           = -5;
    QMAPPIMGIO_TGA_ERROR_IO                         = -6;
    QMAPPIMGIO_TGA_ERROR_OVERFLOW                   = -7;       (* size / offset does not fit (TGA dimensions are 16-bit) *)
    QMAPPIMGIO_TGA_ERROR_TOO_MANY_COLORS            = -8;       (* indexed save: more than 256 unique colors *)
    QMAPPIMGIO_TGA_ERROR_ZERO_SIZE                  = -9;       (* Image_Create with Width = 0 or Height = 0 *)
    QMAPPIMGIO_TGA_ERROR_NULL_POINTER               = -100;
    QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE   = -101;

(*===========================================================*)
(* Pixel formats of in-memory images                         *)
(*===========================================================*)

(* TGA is an 8-bit-per-channel format, so these are the only formats
   exchanged.  Load picks one from the FILE (there is no output-format
   parameter). *)

type
    QMAPPIMGIO_TGA_PIXEL_FORMAT =
        (
            QMAPPIMGIO_TGA_FORMAT_RGB_U8            = 1,        (* QM_RGB_U8   : r g b       *)
            QMAPPIMGIO_TGA_FORMAT_RGBA_U8           = 2,        (* QM_RGBA_U8  : r g b a     *)
            QMAPPIMGIO_TGA_FORMAT_GRAY_U8           = 3,        (* QM_GRAY_U8  : gray        *)
            QMAPPIMGIO_TGA_FORMAT_GRAYA_U8          = 4,        (* QM_GRAYA_U8 : gray, alpha *)

            QMAPPIMGIO_TGA_FORMAT____FORCE32BIT     = $7fffffff (* Force 32-Bit *)
        );

    QMAPPIMGIO_TGA_DESC = packed record
        Width       : QM_ULONG;
        Height      : QM_ULONG;
        Format      : QMAPPIMGIO_TGA_PIXEL_FORMAT;
    end;

    QMAPPIMGIO_TGA_IMAGE = packed record
        Reserved    : QM_ULONG;
    end;

    PQMAPPIMGIO_TGA_IMAGE =
    ^QMAPPIMGIO_TGA_IMAGE;

    PPQMAPPIMGIO_TGA_IMAGE =
    ^PQMAPPIMGIO_TGA_IMAGE;

(*===========================================================*)
(* Save options                                              *)
(*===========================================================*)

    QMAPPIMGIO_TGA_COLOR_TYPE =
        (
            QMAPPIMGIO_TGA_COLORTYPE_AUTO           = 0,        (* GRAY for GRAY_U8 / GRAYA_U8 images,
                                                                   TRUECOLOR for RGB_U8 / RGBA_U8 images *)
            QMAPPIMGIO_TGA_COLORTYPE_TRUECOLOR      = 1,        (* image type 2 / 10 (gray sources: R = G = B) *)
            QMAPPIMGIO_TGA_COLORTYPE_INDEXED        = 2,        (* image type 1 / 9, exact palette *)
            QMAPPIMGIO_TGA_COLORTYPE_GRAY           = 3,        (* image type 3 / 11.  RGB sources: luma (lossy
                                                                   if not R = G = B).  Gray sources: copied exactly *)

            QMAPPIMGIO_TGA_COLORTYPE____FORCE32BIT  = $7fffffff (* Force 32-Bit *)
        );

    QMAPPIMGIO_TGA_BIT_DEPTH =
        (
            QMAPPIMGIO_TGA_BITDEPTH_AUTO            = 0,
            QMAPPIMGIO_TGA_BITDEPTH_8               = 8,        (* INDEXED or GRAY (index / gray bits) *)
            QMAPPIMGIO_TGA_BITDEPTH_16              = 16,       (* TRUECOLOR: 5-5-5 + optional 1-bit alpha
                                                                   GRAY: 8-bit gray + 8-bit alpha (needs alpha) *)
            QMAPPIMGIO_TGA_BITDEPTH_24              = 24,       (* TRUECOLOR: BGR *)
            QMAPPIMGIO_TGA_BITDEPTH_32              = 32,       (* TRUECOLOR: BGRA *)

            QMAPPIMGIO_TGA_BITDEPTH____FORCE32BIT   = $7fffffff (* Force 32-Bit *)
        );

    QMAPPIMGIO_TGA_ALPHA_MODE =
        (
            QMAPPIMGIO_TGA_ALPHA_AUTO               = 0,        (* store alpha when the image has it (RGBA_U8 / GRAYA_U8).
                                                                   If an explicit BitDepth cannot hold alpha (24-bit
                                                                   true-color, 8-bit gray) it is dropped; 16-bit gray
                                                                   always has it *)
            QMAPPIMGIO_TGA_ALPHA_DISABLE            = 1,        (* never store alpha (source alpha is dropped) *)
            QMAPPIMGIO_TGA_ALPHA_ENABLE             = 2,        (* always store alpha (an RGB / GRAY source is opaque) *)

            QMAPPIMGIO_TGA_ALPHA____FORCE32BIT      = $7fffffff (* Force 32-Bit *)
        );

    QMAPPIMGIO_TGA_LUMA =
        (
            QMAPPIMGIO_TGA_LUMA_REC601              = 0,        (* (77 R + 150 G + 29 B + 128) shr 8 *)
            QMAPPIMGIO_TGA_LUMA_REC709              = 1,        (* (54 R + 183 G + 19 B + 128) shr 8 *)

            QMAPPIMGIO_TGA_LUMA____FORCE32BIT       = $7fffffff (* Force 32-Bit *)
        );

    (* QM_LBOOL fields: assign QM_TRUE / QM_FALSE; on INPUT any nonzero value
       counts as true.  AlphaMode must be one of the three ALPHA_ values. *)
    QMAPPIMGIO_TGA_SAVE_OPTIONS = packed record
        ColorType               : QMAPPIMGIO_TGA_COLOR_TYPE;    (* AUTO follows the image: gray image -> GRAY,
                                                                   color image -> TRUECOLOR *)
        BitDepth                : QMAPPIMGIO_TGA_BIT_DEPTH;     (* AUTO or explicit (see the README table) *)
        AlphaMode               : QMAPPIMGIO_TGA_ALPHA_MODE;
        Compress                : QM_LBOOL;                     (* QM_TRUE: RLE (type 9 / 10 / 11) *)
        TopDown                 : QM_LBOOL;                     (* QM_TRUE: rows stored top-first *)
        AlphaPremultiplied      : QM_LBOOL;                     (* only RECORDS (AttributesType 4) that the RGB you
                                                                   pass is premultiplied; data untouched.  Requires
                                                                   alpha to be stored *)
        WriteExtension          : QM_LBOOL;                     (* QM_TRUE: write TGA 2.0 footer + Extension Area *)
        GammaNumerator          : QM_ULONG;                     (* written into the Extension Area (metadata only,   *)
        GammaDenominator        : QM_ULONG;                     (* pixels are NOT changed).  0 / 0 = none.  Values
                                                                   must fit 16 bits; numerator <> 0 needs denominator
                                                                   <> 0.  A gamma implies WriteExtension *)
        LumaMode                : QMAPPIMGIO_TGA_LUMA;          (* GRAY from an RGB / RGBA source only (gray sources
                                                                   are copied without any conversion) *)
        Reserved                : QM_ULONG;                     (* must be 0 *)
    end;

(*===========================================================*)
(* Information reported by Load (all optional to read)       *)
(*===========================================================*)

    (* Nothing in this structure changes the pixels the loader returns.
       All QM_LBOOL fields are exactly QM_TRUE or QM_FALSE. *)
    QMAPPIMGIO_TGA_INFO = packed record
        (* as stored in the header *)
        ImageType               : QM_ULONG;     (* 1, 2, 3 (raw) or 9, 10, 11 (RLE) *)
        PixelDepth              : QM_ULONG;     (* bits per stored pixel *)
        ColorMapEntryBits       : QM_ULONG;     (* 0 when the file has no color map *)
        IsIndexed               : QM_LBOOL;     (* image type 1 / 9 *)
        IsGrayscale             : QM_LBOOL;     (* image type 3 / 11 *)
        IsRLE                   : QM_LBOOL;     (* image type 9 / 10 / 11 *)
        TopToBottom             : QM_LBOOL;     (* descriptor bit 5: rows were stored top-first *)
        RightToLeft             : QM_LBOOL;     (* descriptor bit 4: columns were stored right-first *)
        AlphaBitsDescriptor     : QM_ULONG;     (* descriptor bits 3..0 *)

        (* precision *)
        SourceBitsPerChannel    : QM_ULONG;     (* 5 for 15 / 16-bit pixels or palette entries, else 8.
                                                   5-bit values are expanded with round(v * 255 / 31); that is
                                                   exactly reversible: round(x * 31 / 255) gives v back *)

        (* Extension Area (TGA 2.0, only when a valid footer + area exist) *)
        HasExtension            : QM_LBOOL;
        AttributesType          : QM_ULONG;     (* raw byte; 0 when not HasExtension.  0 none, 1 undefined / ignore,
                                                   2 undefined / retain, 3 useful alpha, 4 premultiplied alpha *)
        GammaNumerator          : QM_ULONG;     (* 0 when not HasExtension.  GammaDenominator = 0 means *)
        GammaDenominator        : QM_ULONG;     (* "no gamma given" *)

        (* alpha *)
        HasAlphaChannel         : QM_LBOOL;     (* the returned image Format is RGBA_U8 or GRAYA_U8 *)
        AlphaDeclared           : QM_LBOOL;     (* what the file DECLARES: extension present -> AttributesType is
                                                   3 or 4; otherwise descriptor alpha bits > 0.  Alpha data is
                                                   returned whenever the stored pixel has an alpha component,
                                                   declared or not *)
        AlphaIsPremultiplied    : QM_LBOOL;     (* HasExtension and AttributesType = 4 (data is NOT modified) *)
        AlphaAllZero            : QM_LBOOL;     (* HasAlphaChannel and every alpha value is 0 *)
        AlphaAllOpaque          : QM_LBOOL;     (* HasAlphaChannel and every alpha value is 255 *)
    end;

    PQMAPPIMGIO_TGA_SAVE_OPTIONS =
    ^QMAPPIMGIO_TGA_SAVE_OPTIONS;

    PQMAPPIMGIO_TGA_DESC =
    ^QMAPPIMGIO_TGA_DESC;

    PQMAPPIMGIO_TGA_INFO =
    ^QMAPPIMGIO_TGA_INFO;

(*===========================================================*)

function QMAppImgIO_TGA_PixFmt_GetPixelSize
    (
        Format              : QMAPPIMGIO_TGA_PIXEL_FORMAT
    ): QM_SIZET; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_Desc_Get
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        p_Out_Desc          : PQMAPPIMGIO_TGA_DESC
    ): QM_RESULT; stdcall;

(*===========================================================*)

(* Copies PixelsCount pixels, starting at StartPixel (0 .. WxH - 1).
   PixelsCount = 0 means "up to the end"; StartPixel + PixelsCount must not
   exceed WxH.  Rows are top-down. *)
function QMAppImgIO_TGA_Image_PixelsData_Get
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        StartPixel,
        PixelsCount         : QM_ULONG;
        p_Out_PixelsData    : Pointer
    ): QM_RESULT; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_PixelsData_Set
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        StartPixel,
        PixelsCount         : QM_ULONG;
        p_Src_PixelsData    : Pointer
    ): QM_RESULT; stdcall;

(*===========================================================*)

(* Defaults: ColorType AUTO, BitDepth AUTO, AlphaMode AUTO, Compress = False,
   TopDown = False, no extension, no gamma, REC601.
   With the defaults the file format is chosen from the image's pixel format,
   and loading the saved file returns the same pixel format:
       RGB_U8   -> 24-bit true-color (type 2)
       RGBA_U8  -> 32-bit true-color with alpha (type 2)
       GRAY_U8  ->  8-bit gray (type 3)
       GRAYA_U8 -> 16-bit gray + alpha (type 3) *)
function QMAppImgIO_TGA_SaveOptions_Init
    (
        p_Options           : PQMAPPIMGIO_TGA_SAVE_OPTIONS
    ): QM_RESULT; stdcall;

(*===========================================================*)

(* Allocates a zero-initialised image (Width and Height at least 1; a TGA file
   holds at most 65535 x 65535).  The pointer ^pp_Out_Image must be released
   with Image_Release.  On failure pp_Out_Image^ is not modified. *)
function QMAppImgIO_TGA_Image_Create
    (
        pp_Out_Image        : PPQMAPPIMGIO_TGA_IMAGE;
        p_Desc              : PQMAPPIMGIO_TGA_DESC
    ): QM_RESULT; stdcall;

(*===========================================================*)

procedure QMAppImgIO_TGA_Image_Release
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE
    ); stdcall;

(*===========================================================*)

(* The pixel format follows the file:
     GRAY_U8   8-bit gray (image type 3 / 11)
     GRAYA_U8  16-bit gray (gray + alpha, image type 3 / 11)
     RGBA_U8   32-bit true-color; 16-bit true-color / palette entries whose descriptor
               declares >= 1 alpha bit; 32-bit palette entries
     RGB_U8    everything else (24 / 15-bit, 16-bit without alpha bit, palette without alpha)
   No color, depth or alpha processing is done.  Output scanlines are TOP-DOWN,
   left-to-right.  p_Out_Info may be nil.  On failure pp_Out_Image^ is not modified. *)
function QMAppImgIO_TGA_Image_Create_LoadFromMemory
    (
        pp_Out_Image        : PPQMAPPIMGIO_TGA_IMAGE;
        p_Memory            : Pointer;
        MemorySize          : QM_SIZET;
        p_Out_Info          : PQMAPPIMGIO_TGA_INFO
    ): QM_RESULT; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_Create_LoadFromFile_A
    (
        pp_Out_Image        : PPQMAPPIMGIO_TGA_IMAGE;
        p_FileName          : PQM_ACHAR;
        p_Out_Info          : PQMAPPIMGIO_TGA_INFO
    ): QM_RESULT; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_Create_LoadFromFile_W
    (
        pp_Out_Image        : PPQMAPPIMGIO_TGA_IMAGE;
        p_FileName          : PQM_WCHAR;
        p_Out_Info          : PQMAPPIMGIO_TGA_INFO
    ): QM_RESULT; stdcall;

(*===========================================================*)

(* p_Options = nil means defaults. *)
function QMAppImgIO_TGA_Image_SaveToMemory_GetSize
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        p_Options           : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_Out_RequiredSize  : PQM_SIZET
    ): QM_RESULT; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_SaveToMemory
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        p_Options           : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_Memory            : Pointer;
        MemorySize          : QM_SIZET;
        p_Out_WrittenSize   : PQM_SIZET
    ): QM_RESULT; stdcall;

(*===========================================================*)

(* The image is validated and encoded completely in memory first, so invalid
   input never creates or truncates the destination file. *)
function QMAppImgIO_TGA_Image_SaveToFile_A
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        p_Options           : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_FileName          : PQM_ACHAR
    ): QM_RESULT; stdcall;

(*===========================================================*)

function QMAppImgIO_TGA_Image_SaveToFile_W
    (
        p_Image             : PQMAPPIMGIO_TGA_IMAGE;
        p_Options           : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_FileName          : PQM_WCHAR
    ): QM_RESULT; stdcall;

(*===========================================================*)

implementation

const
    TGA_HEADER_SIZE         = 18;
    TGA_FOOTER_SIZE         = 26;
    TGA_EXT_SIZE            = 495;
    TGA_EXT_GAMMA           = 478;
    TGA_EXT_ATTR            = 494;

type
    PByteArray = ^TByteArray;
    TByteArray = array[0..MaxInt - 1] of Byte;

    PTGAImageRes =
   ^TTGAImageRes;

    PTGAHeader =
   ^TTGAHeader;

    PTGAPalette =
   ^TTGAPalette;

    PTGAPlan =
   ^TTGAPlan;

    PTGASink =
   ^TTGASink;

    TTGAImageRes = record
        Desc                : QMAPPIMGIO_TGA_DESC;
        Scanlines           : PPointer;
        Pixels              : Pointer;
    end;

    TTGAHeader = record
        Width,
        Height,
        ImageType,
        Depth,
        Descriptor,
        AlphaBitsDesc       : QM_ULONG;
        CMType,
        CMFirst,
        CMLen,
        CMBits,
        CMEntryBytes,
        SB                  : QM_ULONG;
        RLE,
        Indexed,
        Gray,
        TopDown,
        RightToLeft,
        OutAlpha            : QM_LBOOL;
        OutFormat           : QMAPPIMGIO_TGA_PIXEL_FORMAT;
        CMOff,
        DataOff,
        LimitEnd            : NativeUInt;
        HasExt              : QM_LBOOL;
        Attr,
        GamN,
        GamD                : QM_ULONG;
    end;

    TTGAPalette = record
        Color   : array[0..255]  of QM_ULONG;
        Count   : QM_ULONG;
        HKey    : array[0..1023] of QM_ULONG;
        HVal    : array[0..1023] of QM_UINT16;
        HUsed   : array[0..1023] of Byte;
    end;

    TTGAPlan = record
        ColorType       : QMAPPIMGIO_TGA_COLOR_TYPE;
        Depth           : QMAPPIMGIO_TGA_BIT_DEPTH;
        SB,
        ImageType       : QM_ULONG;
        AlphaOut,
        RLE,
        TopDown,
        Ext,
        Luma709         : Boolean;

        AttrType,
        GamN,
        GamD,
        CMEntryBits,
        CMEntryBytes,
        CMLen,
        Descriptor      : QM_ULONG;
        Pal             : TTGAPalette;
    end;

    TTGASink = record
        Buf             : PQM_UINT8;
        Cap,
        Pos             : UInt64;
        Overflow        : Boolean;
    end;




function B(P: Pointer; Ofs: NativeUInt): Byte; inline;
begin
  Result := PByteArray(P)^[Ofs];
end;

procedure PutB(P: Pointer; Ofs: NativeUInt; V: Byte); inline;
begin
  PByteArray(P)^[Ofs] := V;
end;

function U16(P: Pointer; Ofs: NativeUInt = 0): QM_ULONG; inline;
begin
  Result := QM_ULONG(B(P, Ofs)) or (QM_ULONG(B(P, Ofs + 1)) shl 8);
end;

function U32(P: Pointer; Ofs: NativeUInt = 0): QM_ULONG; inline;
begin
  Result := QM_ULONG(B(P, Ofs)) or (QM_ULONG(B(P, Ofs + 1)) shl 8) or
    (QM_ULONG(B(P, Ofs + 2)) shl 16) or (QM_ULONG(B(P, Ofs + 3)) shl 24);
end;

procedure Put16(P: Pointer; Ofs: NativeUInt; V: QM_ULONG); inline;
begin
  PutB(P, Ofs, Byte(V));
  PutB(P, Ofs + 1, Byte(V shr 8));
end;

procedure Put32(P: Pointer; Ofs: NativeUInt; V: QM_ULONG); inline;
begin
  PutB(P, Ofs, Byte(V));
  PutB(P, Ofs + 1, Byte(V shr 8));
  PutB(P, Ofs + 2, Byte(V shr 16));
  PutB(P, Ofs + 3, Byte(V shr 24));
end;

function MulSize(A, C: NativeUInt; out R: NativeUInt): Boolean;
begin
  if (A <> 0) and (C > High(NativeUInt) div A) then
  begin
    R := 0;
    Exit(False);
  end;
  R := A * C;
  Result := True;
end;

function FormatValid(F: QMAPPIMGIO_TGA_PIXEL_FORMAT): Boolean; inline;
begin
  Result := (F >= QMAPPIMGIO_TGA_FORMAT_RGB_U8) and
    (F <= QMAPPIMGIO_TGA_FORMAT_GRAYA_U8);
end;

function FormatIsGray(F: QMAPPIMGIO_TGA_PIXEL_FORMAT): Boolean; inline;
begin
  Result := (F = QMAPPIMGIO_TGA_FORMAT_GRAY_U8) or
    (F = QMAPPIMGIO_TGA_FORMAT_GRAYA_U8);
end;

function FormatHasAlpha(F: QMAPPIMGIO_TGA_PIXEL_FORMAT): Boolean; inline;
begin
  Result := (F = QMAPPIMGIO_TGA_FORMAT_RGBA_U8) or
    (F = QMAPPIMGIO_TGA_FORMAT_GRAYA_U8);
end;

function PixelSize(F: QMAPPIMGIO_TGA_PIXEL_FORMAT): NativeUInt; inline;
begin
  case F of
    QMAPPIMGIO_TGA_FORMAT_RGB_U8: Result := 3;
    QMAPPIMGIO_TGA_FORMAT_RGBA_U8: Result := 4;
    QMAPPIMGIO_TGA_FORMAT_GRAY_U8: Result := 1;
    QMAPPIMGIO_TGA_FORMAT_GRAYA_U8: Result := 2;
  else
    Result := 0;
  end;
end;

function Up5(V: QM_ULONG): Byte; inline;
begin
  Result := Byte((V * 255 + 15) div 31);
end;

function Down5(V: QM_ULONG): QM_ULONG; inline;
begin
  Result := (V * 31 + 127) div 255;
end;

function ImageRes(P: PQMAPPIMGIO_TGA_IMAGE): PTGAImageRes; inline;
begin
  Result := PTGAImageRes(P);
end;

function QMAppImgIO_TGA_PixFmt_GetPixelSize(Format: QMAPPIMGIO_TGA_PIXEL_FORMAT): QM_SIZET stdcall;
begin
  Result := PixelSize(Format);
end;

function QMAppImgIO_TGA_Image_Create(pp_Out_Image: PPQMAPPIMGIO_TGA_IMAGE;
  p_Desc: PQMAPPIMGIO_TGA_DESC): QM_RESULT stdcall;
var
  R: PTGAImageRes;
  RowBytes, TotalBytes, PtrBytes, PS: NativeUInt;
  Y: QM_ULONG;
begin
  if (pp_Out_Image = QM_NULL) or (p_Desc = QM_NULL) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if (p_Desc^.Width = 0) or (p_Desc^.Height = 0) then
    Exit(QMAPPIMGIO_TGA_ERROR_ZERO_SIZE);
  PS := PixelSize(p_Desc^.Format);
  if PS = 0 then
    Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
  if not MulSize(p_Desc^.Width, PS, RowBytes) or
     not MulSize(RowBytes, p_Desc^.Height, TotalBytes) or
     not MulSize(SizeOf(Pointer), p_Desc^.Height, PtrBytes) then
    Exit(QMAPPIMGIO_TGA_ERROR_OVERFLOW);
  R := QM_NULL;
  try
    GetMem(R, SizeOf(TTGAImageRes));
    FillChar(R^, SizeOf(TTGAImageRes), 0);
    R^.Desc.Format := p_Desc^.Format;
    GetMem(R^.Scanlines, PtrBytes);
    GetMem(R^.Pixels, TotalBytes);
    FillChar(R^.Pixels^, TotalBytes, 0);
    for Y := 0 to p_Desc^.Height - 1 do
      PPointer(NativeUInt(R^.Scanlines) + NativeUInt(Y) * SizeOf(Pointer))^ :=
        Pointer(NativeUInt(R^.Pixels) + NativeUInt(Y) * RowBytes);
    R^.Desc := p_Desc^;
    pp_Out_Image^ := PQMAPPIMGIO_TGA_IMAGE(R);
    Result := 0;
  except
    if R <> QM_NULL then
    begin
      if R^.Pixels <> QM_NULL then FreeMem(R^.Pixels);
      if R^.Scanlines <> QM_NULL then FreeMem(R^.Scanlines);
      FreeMem(R);
    end;
    Result := QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY;
  end;
end;

procedure QMAppImgIO_TGA_Image_Release(p_Image: PQMAPPIMGIO_TGA_IMAGE); stdcall;
var
  R: PTGAImageRes;
begin
  if p_Image = QM_NULL then Exit;
  R := ImageRes(p_Image);
  if R^.Pixels <> QM_NULL then FreeMem(R^.Pixels);
  if R^.Scanlines <> QM_NULL then FreeMem(R^.Scanlines);
  FillChar(R^, SizeOf(TTGAImageRes), 0);
  FreeMem(R);
end;

function ParseTGA(D: Pointer; DataSize: NativeUInt; out H: TTGAHeader): QM_RESULT;
var
  IDLen, ExtOff, DevOff: QM_ULONG;
  CMBytes, DataOff64, Pixels, Avail, Need: UInt64;
  Footer: Boolean;
begin
  FillChar(H, SizeOf(H), 0);
  if DataSize < TGA_HEADER_SIZE then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  IDLen := B(D, 0);
  H.CMType := B(D, 1);
  H.ImageType := B(D, 2);
  H.CMFirst := U16(D, 3);
  H.CMLen := U16(D, 5);
  H.CMBits := B(D, 7);
  H.Width := U16(D, 12);
  H.Height := U16(D, 14);
  H.Depth := B(D, 16);
  H.Descriptor := B(D, 17);
  if H.CMType > 1 then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
  case H.ImageType of
    1, 9: H.Indexed := QM_TRUE;
    2, 10: ;
    3, 11: H.Gray := QM_TRUE;
    32, 33: Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
  else
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  end;
  H.RLE := QM_ToBool((H.ImageType >= 9) and (H.ImageType <= 11));
  if (H.Width = 0) or (H.Height = 0) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  if (H.Descriptor and $C0) <> 0 then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
  H.TopDown := QM_ToBool((H.Descriptor and $20) <> 0);
  H.RightToLeft := QM_ToBool((H.Descriptor and $10) <> 0);
  H.AlphaBitsDesc := H.Descriptor and $0F;

  if QM_BoolIs(H.Indexed) then
  begin
    if not (H.Depth in [8, 15, 16]) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    if H.Depth = 8 then H.SB := 1 else H.SB := 2;
  end
  else if QM_BoolIs(H.Gray) then
  begin
    if not (H.Depth in [8, 16]) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    H.SB := H.Depth div 8;
  end
  else
  begin
    if not (H.Depth in [15, 16, 24, 32]) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    H.SB := (H.Depth + 7) div 8;
  end;

  CMBytes := 0;
  if (H.CMType = 1) and (H.CMLen > 0) then
  begin
    if QM_BoolIs(H.Indexed) then
    begin
      case H.CMBits of
        15, 16: H.CMEntryBytes := 2;
        24: H.CMEntryBytes := 3;
        32: H.CMEntryBytes := 4;
      else
        Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
      end;
    end
    else
    begin
      if H.CMBits = 0 then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
      H.CMEntryBytes := (H.CMBits + 7) div 8;
    end;
    CMBytes := UInt64(H.CMLen) * H.CMEntryBytes;
  end;
  if QM_BoolIs(H.Indexed) and ((H.CMType <> 1) or (H.CMLen = 0)) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  H.CMOff := TGA_HEADER_SIZE + IDLen;
  DataOff64 := UInt64(TGA_HEADER_SIZE) + IDLen + CMBytes;
  if DataOff64 > DataSize then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  H.DataOff := NativeUInt(DataOff64);
  H.LimitEnd := DataSize;
  Footer := False;
  ExtOff := 0;
  DevOff := 0;
  if (DataSize >= TGA_HEADER_SIZE + TGA_FOOTER_SIZE) and
     (CompareMem(Pointer(NativeUInt(D) + DataSize - 18), PQM_ACHAR(AnsiString('TRUEVISION-XFILE')), 16)) and
     (B(D, DataSize - 2) = Ord('.')) and (B(D, DataSize - 1) = 0) then
  begin
    Footer := True;
    H.LimitEnd := DataSize - TGA_FOOTER_SIZE;
    ExtOff := U32(D, DataSize - TGA_FOOTER_SIZE);
    DevOff := U32(D, DataSize - TGA_FOOTER_SIZE + 4);
  end;
  if Footer then
  begin
    if (ExtOff <> 0) and (UInt64(ExtOff) >= H.DataOff) and
       (UInt64(ExtOff) + TGA_EXT_SIZE <= H.LimitEnd) and
       (U16(D, ExtOff) >= TGA_EXT_SIZE) then
    begin
      H.HasExt := QM_TRUE;
      H.GamN := U16(D, ExtOff + TGA_EXT_GAMMA);
      H.GamD := U16(D, ExtOff + TGA_EXT_GAMMA + 2);
      H.Attr := B(D, ExtOff + TGA_EXT_ATTR);
      H.LimitEnd := ExtOff;
    end;
    if (DevOff <> 0) and (UInt64(DevOff) >= H.DataOff) and
       (UInt64(DevOff) < H.LimitEnd) then H.LimitEnd := DevOff;
  end;

  if QM_BoolIs(H.Indexed) then
    H.OutAlpha := QM_ToBool((H.CMBits = 32) or ((H.CMBits = 16) and (H.AlphaBitsDesc >= 1)))
  else if QM_BoolIs(H.Gray) then
    H.OutAlpha := QM_ToBool(H.Depth = 16)
  else
    H.OutAlpha := QM_ToBool((H.Depth = 32) or ((H.Depth = 16) and (H.AlphaBitsDesc >= 1)));

  if QM_BoolIs(H.Gray) then
  begin
    if QM_BoolIs(H.OutAlpha) then H.OutFormat := QMAPPIMGIO_TGA_FORMAT_GRAYA_U8
    else H.OutFormat := QMAPPIMGIO_TGA_FORMAT_GRAY_U8;
  end
  else
  begin
    if QM_BoolIs(H.OutAlpha) then H.OutFormat := QMAPPIMGIO_TGA_FORMAT_RGBA_U8
    else H.OutFormat := QMAPPIMGIO_TGA_FORMAT_RGB_U8;
  end;

  if H.DataOff > H.LimitEnd then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  Pixels := UInt64(H.Width) * H.Height;
  Avail := H.LimitEnd - H.DataOff;
  if QM_BoolIs(H.RLE) then Need := ((Pixels + 127) div 128) * (1 + H.SB)
  else Need := Pixels * H.SB;
  if Need > Avail then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
  Result := 0;
end;

function DecodeRLE(Src: Pointer; SrcSize: NativeUInt; Pixels: UInt64;
  SB: QM_ULONG; Dst: Pointer): QM_RESULT;
var
  Pos: NativeUInt;
  Done: UInt64;
  Hdr, N, I: QM_ULONG;
  Bytes: NativeUInt;
begin
  Pos := 0;
  Done := 0;
  while Done < Pixels do
  begin
    if Pos >= SrcSize then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
    Hdr := B(Src, Pos);
    Inc(Pos);
    N := (Hdr and $7F) + 1;
    if UInt64(N) > Pixels - Done then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
    if (Hdr and $80) <> 0 then
    begin
      if SrcSize - Pos < SB then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
      for I := 0 to N - 1 do
        Move(PByteArray(Src)^[Pos], PByteArray(Dst)^[NativeUInt(Done + I) * SB], SB);
      Inc(Pos, SB);
    end
    else
    begin
      Bytes := NativeUInt(N) * SB;
      if SrcSize - Pos < Bytes then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
      Move(PByteArray(Src)^[Pos], PByteArray(Dst)^[NativeUInt(Done) * SB], Bytes);
      Inc(Pos, Bytes);
    end;
    Inc(Done, N);
  end;
  Result := 0;
end;

procedure Word555(W: QM_ULONG; UseAlpha: Boolean; O: PByte);
begin
  O[0] := Up5((W shr 10) and 31);
  O[1] := Up5((W shr 5) and 31);
  O[2] := Up5(W and 31);
  if UseAlpha then
  begin
    if (W and $8000) <> 0 then O[3] := 255 else O[3] := 0;
  end
  else O[3] := 255;
end;

function ConvertPixel(H: PTGAHeader; D, P: Pointer; O: PByte): QM_RESULT;
var
  Idx: QM_ULONG;
  E: Pointer;
begin
  if QM_BoolIs(H^.Indexed) then
  begin
    if H^.SB = 1 then Idx := B(P, 0) else Idx := U16(P);
    if H^.Depth = 15 then Idx := Idx and $7FFF;
    if (Idx < H^.CMFirst) or (Idx - H^.CMFirst >= H^.CMLen) then
      Exit(QMAPPIMGIO_TGA_ERROR_INVALID_FILE);
    E := Pointer(NativeUInt(D) + H^.CMOff +
      NativeUInt(Idx - H^.CMFirst) * H^.CMEntryBytes);
    if (H^.CMBits = 24) or (H^.CMBits = 32) then
    begin
      O[0] := B(E, 2); O[1] := B(E, 1); O[2] := B(E, 0);
      if H^.CMBits = 32 then O[3] := B(E, 3) else O[3] := 255;
    end
    else
      Word555(U16(E), (H^.AlphaBitsDesc >= 1) and (H^.CMBits = 16), O);
  end
  else if QM_BoolIs(H^.Gray) then
  begin
    O[0] := B(P, 0); O[1] := O[0]; O[2] := O[0];
    if H^.Depth = 16 then O[3] := B(P, 1) else O[3] := 255;
  end
  else if (H^.Depth = 24) or (H^.Depth = 32) then
  begin
    O[0] := B(P, 2); O[1] := B(P, 1); O[2] := B(P, 0);
    if H^.Depth = 32 then O[3] := B(P, 3) else O[3] := 255;
  end
  else
    Word555(U16(P), (H^.Depth = 16) and (H^.AlphaBitsDesc >= 1), O);
  Result := 0;
end;

function QMAppImgIO_TGA_Image_Create_LoadFromMemory(pp_Out_Image: PPQMAPPIMGIO_TGA_IMAGE;
  p_Memory: Pointer; MemorySize: QM_SIZET; p_Out_Info: PQMAPPIMGIO_TGA_INFO): QM_RESULT stdcall;
var
  H: TTGAHeader;
  RawBuf, Raw, RowDst: Pointer;
  O: array[0..3] of Byte;
  Pixels, RawBytes: UInt64;
  Desc: QMAPPIMGIO_TGA_DESC;
  R: QM_RESULT;
  Img: PTGAImageRes;
  X, Y, SX, SY: QM_ULONG;
  AllZero, AllOpaque: Boolean;
  Dest, Src: Pointer;
  PS: NativeUInt;
  Info: PQMAPPIMGIO_TGA_INFO;
begin
  if (pp_Out_Image = QM_NULL) or (p_Memory = QM_NULL) or (MemorySize < 0) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  RawBuf := QM_NULL;
  Img := QM_NULL;
  AllZero := True;
  AllOpaque := True;
  R := ParseTGA(p_Memory, MemorySize, H);
  if R < 0 then Exit(R);
  Pixels := UInt64(H.Width) * H.Height;
  Raw := Pointer(NativeUInt(p_Memory) + H.DataOff);
  if QM_BoolIs(H.RLE) then
  begin
    RawBytes := Pixels * H.SB;
    if RawBytes > High(NativeUInt) then Exit(QMAPPIMGIO_TGA_ERROR_OVERFLOW);
    try GetMem(RawBuf, NativeUInt(RawBytes));
    except Exit(QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY); end;
    R := DecodeRLE(Raw, H.LimitEnd - H.DataOff, Pixels, H.SB, RawBuf);
    if R < 0 then begin FreeMem(RawBuf); Exit(R); end;
    Raw := RawBuf;
  end;
  Desc.Width := H.Width;
  Desc.Height := H.Height;
  Desc.Format := H.OutFormat;
  R := QMAppImgIO_TGA_Image_Create(PPQMAPPIMGIO_TGA_IMAGE(@Img), @Desc);
  if R < 0 then begin if RawBuf <> QM_NULL then FreeMem(RawBuf); Exit(R); end;
  PS := PixelSize(H.OutFormat);
  for Y := 0 to H.Height - 1 do
  begin
    if QM_BoolIs(H.TopDown) then SY := Y else SY := H.Height - 1 - Y;
    RowDst := PPointer(NativeUInt(Img^.Scanlines) + NativeUInt(Y) * SizeOf(Pointer))^;
    for X := 0 to H.Width - 1 do
    begin
      if QM_BoolIs(H.RightToLeft) then SX := H.Width - 1 - X else SX := X;
      Src := Pointer(NativeUInt(Raw) + (NativeUInt(SY) * H.Width + SX) * H.SB);
      R := ConvertPixel(@H, p_Memory, Src, @O[0]);
      if R < 0 then
      begin
        QMAppImgIO_TGA_Image_Release(PQMAPPIMGIO_TGA_IMAGE(Img));
        if RawBuf <> QM_NULL then FreeMem(RawBuf);
        Exit(R);
      end;
      if QM_BoolIs(H.OutAlpha) then
      begin
        if O[3] <> 0 then AllZero := False;
        if O[3] <> 255 then AllOpaque := False;
      end;
      Dest := Pointer(NativeUInt(RowDst) + NativeUInt(X) * PS);
      case H.OutFormat of
        QMAPPIMGIO_TGA_FORMAT_RGBA_U8:
          Move(O[0], Dest^, 4);
        QMAPPIMGIO_TGA_FORMAT_RGB_U8:
          Move(O[0], Dest^, 3);
        QMAPPIMGIO_TGA_FORMAT_GRAYA_U8:
          begin
            PByte(Dest)^ := O[0];
            PByte(NativeUInt(Dest) + 1)^ := O[3];
          end;
        QMAPPIMGIO_TGA_FORMAT_GRAY_U8:
          PByte(Dest)^ := O[0];
      end;
    end;
  end;
  if RawBuf <> QM_NULL then FreeMem(RawBuf);

  if p_Out_Info <> QM_NULL then
  begin
    Info := p_Out_Info;
    FillChar(Info^, SizeOf(Info^), 0);
    Info^.ImageType := H.ImageType;
    Info^.PixelDepth := H.Depth;
    if (H.CMType = 1) and (H.CMLen > 0) then Info^.ColorMapEntryBits := H.CMBits;
    Info^.IsIndexed := H.Indexed;
    Info^.IsGrayscale := H.Gray;
    Info^.IsRLE := H.RLE;
    Info^.TopToBottom := H.TopDown;
    Info^.RightToLeft := H.RightToLeft;
    Info^.AlphaBitsDescriptor := H.AlphaBitsDesc;
    if QM_BoolIs(H.Indexed) then PS := H.CMBits else PS := H.Depth;
    if (not QM_BoolIs(H.Gray)) and ((PS = 15) or (PS = 16)) then Info^.SourceBitsPerChannel := 5
    else Info^.SourceBitsPerChannel := 8;
    Info^.HasExtension := H.HasExt;
    if QM_BoolIs(H.HasExt) then begin Info^.AttributesType := H.Attr; Info^.GammaNumerator := H.GamN; Info^.GammaDenominator := H.GamD; end;
    Info^.HasAlphaChannel := H.OutAlpha;
    if QM_BoolIs(H.HasExt) then Info^.AlphaDeclared := QM_ToBool((H.Attr = 3) or (H.Attr = 4))
    else Info^.AlphaDeclared := QM_ToBool(H.AlphaBitsDesc > 0);
    Info^.AlphaIsPremultiplied := QM_ToBool(QM_BoolIs(H.HasExt) and (H.Attr = 4));
    Info^.AlphaAllZero := QM_ToBool(QM_BoolIs(H.OutAlpha) and AllZero);
    Info^.AlphaAllOpaque := QM_ToBool(QM_BoolIs(H.OutAlpha) and AllOpaque);
  end;
  pp_Out_Image^ := PQMAPPIMGIO_TGA_IMAGE(Img);
  Result := 0;
end;

function ReadAllStream(Stream: TStream; out Buffer: Pointer; out BufferSize: NativeUInt): QM_RESULT;
var
  Size: Int64;
  P: Pointer;
  Used: NativeUInt;
  Chunk, N: Integer;
begin
  Buffer := QM_NULL;
  BufferSize := 0;
  try
    Size := Stream.Size;
  except
    Exit(QMAPPIMGIO_TGA_ERROR_IO);
  end;
  if (Size < 0) or (UInt64(Size) >= UInt64(High(NativeUInt))) then
    Exit(QMAPPIMGIO_TGA_ERROR_OVERFLOW);
  try
    GetMem(P, NativeUInt(Size) + 1);
  except
    Exit(QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY);
  end;
  Used := 0;
  try
    while Used < NativeUInt(Size) do
    begin
      if (NativeUInt(Size) - Used) > $40000000 then Chunk := $40000000
      else Chunk := Integer(NativeUInt(Size) - Used);
      N := Stream.Read(PByte(NativeUInt(P) + Used)^, Chunk);
      if N <= 0 then Break;
      Inc(Used, NativeUInt(N));
    end;
  except
    FreeMem(P);
    Exit(QMAPPIMGIO_TGA_ERROR_IO);
  end;
  Buffer := P;
  BufferSize := Used;
  Result := 0;
end;

function LoadFileStream(Stream: TStream; pp_Out_Image: PPQMAPPIMGIO_TGA_IMAGE;
  p_Out_Info: PQMAPPIMGIO_TGA_INFO): QM_RESULT;
var
  Buf: Pointer;
  N: NativeUInt;
begin
  Result := ReadAllStream(Stream, Buf, N);
  if Result < 0 then Exit;
  try
    Result := QMAppImgIO_TGA_Image_Create_LoadFromMemory(pp_Out_Image, Buf, N, p_Out_Info);
  finally
    FreeMem(Buf);
  end;
end;

function QMAppImgIO_TGA_Image_Create_LoadFromFile_A
    (
        pp_Out_Image    : PPQMAPPIMGIO_TGA_IMAGE;
        p_FileName      : PQM_ACHAR;
        p_Out_Info      : PQMAPPIMGIO_TGA_INFO): QM_RESULT stdcall;
var
  S: TFileStream;
begin
  if (pp_Out_Image = QM_NULL) or (p_FileName = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  try
    S := TFileStream.Create(string(AnsiString(p_FileName)), fmOpenRead or fmShareDenyNone);
  except
    Exit(QMAPPIMGIO_TGA_ERROR_IO);
  end;
  try Result := LoadFileStream(S, pp_Out_Image, p_Out_Info);
  finally S.Free; end;
end;

function QMAppImgIO_TGA_Image_Create_LoadFromFile_W
    (
        pp_Out_Image        : PPQMAPPIMGIO_TGA_IMAGE;
        p_FileName          : PQM_WCHAR;
        p_Out_Info          : PQMAPPIMGIO_TGA_INFO): QM_RESULT stdcall;
var
  S: TFileStream;
begin
  if (pp_Out_Image = QM_NULL) or (p_FileName = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  try
    S := TFileStream.Create(string(p_FileName), fmOpenRead or fmShareDenyNone);
  except
    Exit(QMAPPIMGIO_TGA_ERROR_IO);
  end;
  try Result := LoadFileStream(S, pp_Out_Image, p_Out_Info);
  finally S.Free; end;
end;

function QMAppImgIO_TGA_SaveOptions_Init(p_Options: PQMAPPIMGIO_TGA_SAVE_OPTIONS): QM_RESULT stdcall;
begin
  if p_Options = QM_NULL then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  p_Options^.ColorType := QMAPPIMGIO_TGA_COLORTYPE_AUTO;
  p_Options^.BitDepth := QMAPPIMGIO_TGA_BITDEPTH_AUTO;
  p_Options^.AlphaMode := QMAPPIMGIO_TGA_ALPHA_AUTO;
  p_Options^.Compress := QM_FALSE;
  p_Options^.TopDown := QM_FALSE;
  p_Options^.AlphaPremultiplied := QM_FALSE;
  p_Options^.WriteExtension := QM_FALSE;
  p_Options^.GammaNumerator := 0;
  p_Options^.GammaDenominator := 0;
  p_Options^.LumaMode := QMAPPIMGIO_TGA_LUMA_REC601;
  p_Options^.Reserved := 0;
  Result := 0;
end;

function HashKey(Key: QM_ULONG): QM_ULONG; inline;
begin
  Result := QM_ULONG(UInt64(Key) * 2654435761) shr 22;        (* 10 bits: 0 .. 1023 *)
end;

function PaletteFind(P: PTGAPalette; Key: QM_ULONG; out Idx: QM_ULONG): Boolean;
var H: QM_ULONG;
begin
  H := HashKey(Key);
  while P^.HUsed[H] <> 0 do
  begin
    if P^.HKey[H] = Key then begin Idx := P^.HVal[H]; Exit(True); end;
    H := (H + 1) and 1023;
  end;
  Result := False;
end;

function PaletteAdd(P: PTGAPalette; Key: QM_ULONG): Boolean;
var H: QM_ULONG;
begin
  if P^.Count >= 256 then Exit(False);
  H := HashKey(Key);
  while P^.HUsed[H] <> 0 do H := (H + 1) and 1023;
  P^.HUsed[H] := 1;
  P^.HKey[H] := Key;
  P^.HVal[H] := QM_UINT16(P^.Count);
  P^.Color[P^.Count] := Key;
  Inc(P^.Count);
  Result := True;
end;

procedure GetPixel(R: PTGAImageRes; Y, X: QM_ULONG; O: PByte);
var P: Pointer;
begin
  P := Pointer(NativeUInt(PPointer(NativeUInt(R^.Scanlines) + NativeUInt(Y) * SizeOf(Pointer))^) +
    NativeUInt(X) * PixelSize(R^.Desc.Format));
  case R^.Desc.Format of
    QMAPPIMGIO_TGA_FORMAT_RGBA_U8: Move(P^, O^, 4);
    QMAPPIMGIO_TGA_FORMAT_GRAYA_U8:
      begin O[0] := PByte(P)^; O[1] := O[0]; O[2] := O[0]; O[3] := PByte(NativeUInt(P) + 1)^; end;
    QMAPPIMGIO_TGA_FORMAT_GRAY_U8:
      begin O[0] := PByte(P)^; O[1] := O[0]; O[2] := O[0]; O[3] := 255; end;
  else
    begin O[0] := PByte(P)^; O[1] := PByte(NativeUInt(P) + 1)^; O[2] := PByte(NativeUInt(P) + 2)^; O[3] := 255; end;
  end;
end;

function MakeKey(Pl: PTGAPlan; C: PByte): QM_ULONG; inline;
begin
  if Pl^.AlphaOut then Result := (QM_ULONG(C[3]) shl 24) or
    (QM_ULONG(C[0]) shl 16) or (QM_ULONG(C[1]) shl 8) or C[2]
  else Result := (QM_ULONG(C[0]) shl 16) or (QM_ULONG(C[1]) shl 8) or C[2];
end;

function BuildPalette(R: PTGAImageRes; Pl: PTGAPlan): QM_RESULT;
var X, Y, Idx, W, H: QM_ULONG; C: array[0..3] of Byte; Key: QM_ULONG;
begin
  W := R^.Desc.Width; H := R^.Desc.Height;
  for Y := 0 to H - 1 do
    for X := 0 to W - 1 do
    begin
      GetPixel(R, Y, X, @C[0]);
      Key := MakeKey(Pl, @C[0]);
      if not PaletteFind(@Pl^.Pal, Key, Idx) and not PaletteAdd(@Pl^.Pal, Key) then
        Exit(QMAPPIMGIO_TGA_ERROR_TOO_MANY_COLORS);
    end;
  Pl^.CMLen := Pl^.Pal.Count;
  Result := 0;
end;

function ResolvePlan(R: PTGAImageRes; OptIn: PQMAPPIMGIO_TGA_SAVE_OPTIONS;
  Pl: PTGAPlan): QM_RESULT;
var Def: QMAPPIMGIO_TGA_SAVE_OPTIONS; Opt: PQMAPPIMGIO_TGA_SAVE_OPTIONS;
  CT : QMAPPIMGIO_TGA_COLOR_TYPE;
  BD : QMAPPIMGIO_TGA_BIT_DEPTH;
  AM : QMAPPIMGIO_TGA_ALPHA_MODE;
  Y: Int32;
  Alpha, Premult: Boolean;
begin
  if (R = QM_NULL) or (R^.Scanlines = QM_NULL) or (R^.Desc.Width = 0) or (R^.Desc.Height = 0) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if not FormatValid(R^.Desc.Format) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
  if (R^.Desc.Width > 65535) or (R^.Desc.Height > 65535) then Exit(QMAPPIMGIO_TGA_ERROR_OVERFLOW);
  for Y := 0 to Int32(R^.Desc.Height) - 1 do
    if PPointer(NativeUInt(R^.Scanlines) + NativeUInt(Y) * SizeOf(Pointer))^ = QM_NULL then
      Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if OptIn = QM_NULL then
  begin
    QMAppImgIO_TGA_SaveOptions_Init(@Def);
    Opt := @Def;
  end
  else Opt := OptIn;
  if Opt^.Reserved <> 0 then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  CT := Opt^.ColorType; BD := Opt^.BitDepth; AM := Opt^.AlphaMode;
  if not (AM in [QMAPPIMGIO_TGA_ALPHA_DISABLE, QMAPPIMGIO_TGA_ALPHA_ENABLE, QMAPPIMGIO_TGA_ALPHA_AUTO]) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if not (CT in [QMAPPIMGIO_TGA_COLORTYPE_AUTO, QMAPPIMGIO_TGA_COLORTYPE_TRUECOLOR,
    QMAPPIMGIO_TGA_COLORTYPE_INDEXED, QMAPPIMGIO_TGA_COLORTYPE_GRAY]) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
    if not (BD in [
        QMAPPIMGIO_TGA_BITDEPTH_AUTO,
        QMAPPIMGIO_TGA_BITDEPTH_8,
        QMAPPIMGIO_TGA_BITDEPTH_16,
        QMAPPIMGIO_TGA_BITDEPTH_24,
        QMAPPIMGIO_TGA_BITDEPTH_32
        ]) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if not (Opt^.LumaMode in [QMAPPIMGIO_TGA_LUMA_REC601, QMAPPIMGIO_TGA_LUMA_REC709]) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  if (Opt^.GammaNumerator > 65535) or (Opt^.GammaDenominator > 65535) or
    ((Opt^.GammaNumerator <> 0) and (Opt^.GammaDenominator = 0)) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);

  FillChar(Pl^, SizeOf(Pl^), 0);
  Pl^.TopDown := Opt^.TopDown <> 0;
  Pl^.RLE := Opt^.Compress <> 0;
  Pl^.Luma709 := Opt^.LumaMode = QMAPPIMGIO_TGA_LUMA_REC709;
  Pl^.GamN := Opt^.GammaNumerator; Pl^.GamD := Opt^.GammaDenominator;
  Premult := Opt^.AlphaPremultiplied <> 0;
  Pl^.Ext := (Opt^.WriteExtension <> 0) or (Opt^.GammaDenominator <> 0) or Premult;
  if CT = QMAPPIMGIO_TGA_COLORTYPE_AUTO then
  begin
    if FormatIsGray(R^.Desc.Format) then CT := QMAPPIMGIO_TGA_COLORTYPE_GRAY
    else CT := QMAPPIMGIO_TGA_COLORTYPE_TRUECOLOR;
  end;
  Pl^.ColorType := CT;
  Alpha := False;
  if AM = QMAPPIMGIO_TGA_ALPHA_ENABLE then Alpha := True
  else if AM = QMAPPIMGIO_TGA_ALPHA_AUTO then
  begin
    Alpha := FormatHasAlpha(R^.Desc.Format);
    if (CT = QMAPPIMGIO_TGA_COLORTYPE_TRUECOLOR) and (BD = QMAPPIMGIO_TGA_BITDEPTH_24) then Alpha := False
    else if CT = QMAPPIMGIO_TGA_COLORTYPE_GRAY then
    begin
      if BD = QMAPPIMGIO_TGA_BITDEPTH_8 then Alpha := False;
      if BD = QMAPPIMGIO_TGA_BITDEPTH_16 then Alpha := True;
    end;
  end;
  if Premult and not Alpha then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);

  if CT = QMAPPIMGIO_TGA_COLORTYPE_TRUECOLOR then
  begin
    if BD = QMAPPIMGIO_TGA_BITDEPTH_AUTO then if Alpha then BD := QMAPPIMGIO_TGA_BITDEPTH_32 else BD := QMAPPIMGIO_TGA_BITDEPTH_24;
    if not (BD in [
        QMAPPIMGIO_TGA_BITDEPTH_16,
        QMAPPIMGIO_TGA_BITDEPTH_24,
        QMAPPIMGIO_TGA_BITDEPTH_32]) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    if Alpha and (BD = QMAPPIMGIO_TGA_BITDEPTH_24) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    Pl^.Depth := BD; Pl^.SB := QM_ULONG(BD) div 8;
    if Pl^.RLE then Pl^.ImageType := 10 else Pl^.ImageType := 2;
    Pl^.AlphaOut := Alpha;
    if Alpha then if BD = QMAPPIMGIO_TGA_BITDEPTH_16 then Pl^.Descriptor := 1 else Pl^.Descriptor := 8;
  end
  else if CT = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
  begin
    if BD = QMAPPIMGIO_TGA_BITDEPTH_AUTO then BD := QMAPPIMGIO_TGA_BITDEPTH_8;
    if BD <> QMAPPIMGIO_TGA_BITDEPTH_8 then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    Pl^.Depth := QMAPPIMGIO_TGA_BITDEPTH_8; Pl^.SB := 1;
    if Pl^.RLE then Pl^.ImageType := 9 else Pl^.ImageType := 1;
    Pl^.AlphaOut := Alpha;
    if Alpha then begin Pl^.CMEntryBits := 32; Pl^.CMEntryBytes := 4; Pl^.Descriptor := 8; end
    else begin Pl^.CMEntryBits := 24; Pl^.CMEntryBytes := 3; end;
  end
  else
  begin
    if BD = QMAPPIMGIO_TGA_BITDEPTH_AUTO then if Alpha then BD := QMAPPIMGIO_TGA_BITDEPTH_16 else BD := QMAPPIMGIO_TGA_BITDEPTH_8;
    if not (BD in [
        QMAPPIMGIO_TGA_BITDEPTH_8,
        QMAPPIMGIO_TGA_BITDEPTH_16]) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    if Alpha and (BD = QMAPPIMGIO_TGA_BITDEPTH_8) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    if (not Alpha) and (BD = QMAPPIMGIO_TGA_BITDEPTH_16) then Exit(QMAPPIMGIO_TGA_ERROR_UNSUPPORTED);
    Pl^.Depth := BD; Pl^.SB := QM_ULONG(BD) div 8;
    if Pl^.RLE then Pl^.ImageType := 11 else Pl^.ImageType := 3;
    Pl^.AlphaOut := Alpha;
    if Alpha then Pl^.Descriptor := 8;
  end;
  if Pl^.TopDown then Pl^.Descriptor := Pl^.Descriptor or $20;
  if Pl^.AlphaOut then if Premult then Pl^.AttrType := 4 else Pl^.AttrType := 3;
  Result := 0;
end;

function BuildRow(R: PTGAImageRes; Pl: PTGAPlan; Y: QM_ULONG; Row: Pointer): QM_RESULT;
var X, G, W: QM_ULONG; C: array[0..3] of Byte; O: Pointer; Idx, V: QM_ULONG;
begin
  W := R^.Desc.Width;
  for X := 0 to W - 1 do
  begin
    GetPixel(R, Y, X, @C[0]);
    O := Pointer(NativeUInt(Row) + NativeUInt(X) * Pl^.SB);
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
    begin
      if not PaletteFind(@Pl^.Pal, MakeKey(Pl, @C[0]), Idx) then
        Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
      PByte(O)^ := Byte(Idx);
    end
    else if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_GRAY then
    begin
      if Pl^.Luma709 then G := (54 * C[0] + 183 * C[1] + 19 * C[2] + 128) shr 8
      else G := (77 * C[0] + 150 * C[1] + 29 * C[2] + 128) shr 8;
      PByte(O)^ := Byte(G);
      if Pl^.AlphaOut then PByte(NativeUInt(O) + 1)^ := C[3];
    end
    else if Pl^.Depth = QMAPPIMGIO_TGA_BITDEPTH_16 then
    begin
      V := 0;
      if Pl^.AlphaOut and (C[3] >= 128) then V := $8000;
      V := V or (Down5(C[0]) shl 10) or (Down5(C[1]) shl 5) or Down5(C[2]);
      Put16(O, 0, V);
    end
    else
    begin
      PByte(O)^ := C[2]; PByte(NativeUInt(O) + 1)^ := C[1]; PByte(NativeUInt(O) + 2)^ := C[0];
      if Pl^.Depth = QMAPPIMGIO_TGA_BITDEPTH_32 then
        if Pl^.AlphaOut then PByte(NativeUInt(O) + 3)^ := C[3]
        else PByte(NativeUInt(O) + 3)^ := 255;
    end;
  end;
  Result := 0;
end;

procedure SinkPut(S: PTGASink; V: QM_ULONG);
begin
  {$POINTERMATH ON}
  if S^.Buf <> QM_NULL then
  begin
    if S^.Pos < S^.Cap then S^.Buf[NativeUInt(S^.Pos)] := Byte(V)
    else S^.Overflow := True;
  end;
  Inc(S^.Pos);
  {$POINTERMATH OFF}
end;

function PixelsEqual(Row: Pointer; A, C, SB: QM_ULONG): Boolean;
begin
  Result := CompareMem(Pointer(NativeUInt(Row) + NativeUInt(A) * SB),
    Pointer(NativeUInt(Row) + NativeUInt(C) * SB), SB);
end;

procedure RLERow(S: PTGASink; Row: Pointer; W, SB: QM_ULONG);
var X, Run, Lit, I, K: QM_ULONG; P: Pointer;
begin
  X := 0;
  while X < W do
  begin
    Run := 1;
    while (X + Run < W) and (Run < 128) and PixelsEqual(Row, X, X + Run, SB) do Inc(Run);
    if Run >= 2 then
    begin
      SinkPut(S, $80 or (Run - 1));
      P := Pointer(NativeUInt(Row) + NativeUInt(X) * SB);
      for K := 0 to SB - 1 do SinkPut(S, PByte(NativeUInt(P) + K)^);
      Inc(X, Run);
      Continue;
    end;
    Lit := 1;
    while (X + Lit < W) and (Lit < 128) do
    begin
      if (X + Lit + 1 < W) and PixelsEqual(Row, X + Lit, X + Lit + 1, SB) then Break;
      Inc(Lit);
    end;
    SinkPut(S, Lit - 1);
    for I := 0 to Lit - 1 do
    begin
      P := Pointer(NativeUInt(Row) + NativeUInt(X + I) * SB);
      for K := 0 to SB - 1 do SinkPut(S, PByte(NativeUInt(P) + K)^);
    end;
    Inc(X, Lit);
  end;
end;

function SaveCore(R: PTGAImageRes; Opt: PQMAPPIMGIO_TGA_SAVE_OPTIONS;
  Memory: Pointer; MemorySize: NativeUInt; out Written: NativeUInt;
  AllocOut: PPointer): QM_RESULT;
var
  Pl: PTGAPlan;
  Row, D, Own: Pointer;
  Res: QM_RESULT;
  CMBytes, Prefix, DataBytes, Total: UInt64;
  I, Y, H, W: QM_ULONG;
  CountSink, WriteSink: TTGASink;
  WriteMode: Boolean;
  Dest: Pointer;
  ExtOff: QM_ULONG;
begin
  Written := 0;
  if AllocOut <> QM_NULL then AllocOut^ := QM_NULL;
  WriteMode := (Memory <> QM_NULL) or (AllocOut <> QM_NULL);
  Pl := QM_NULL; Row := QM_NULL; Own := QM_NULL; D := QM_NULL;
  try
    GetMem(Pl, SizeOf(TTGAPlan));
  except
    Exit(QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY);
  end;
  try
    Res := ResolvePlan(R, Opt, Pl);
    if Res < 0 then Exit(Res);
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
    begin
      Res := BuildPalette(R, Pl);
      if Res < 0 then Exit(Res);
    end;
    W := R^.Desc.Width; H := R^.Desc.Height;
    try GetMem(Row, NativeUInt(W) * Pl^.SB);
    except Exit(QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY); end;
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
      CMBytes := UInt64(Pl^.CMLen) * Pl^.CMEntryBytes
    else CMBytes := 0;
    Prefix := TGA_HEADER_SIZE + CMBytes;
    if Pl^.RLE then
    begin
      FillChar(CountSink, SizeOf(CountSink), 0);
      for I := 0 to H - 1 do
      begin
        if Pl^.TopDown then Y := I else Y := H - 1 - I;
        Res := BuildRow(R, Pl, Y, Row);
        if Res < 0 then Exit(Res);
        RLERow(@CountSink, Row, W, Pl^.SB);
      end;
      DataBytes := CountSink.Pos;
    end
    else DataBytes := UInt64(W) * H * Pl^.SB;
    Total := Prefix + DataBytes;
    if Pl^.Ext then Inc(Total, TGA_EXT_SIZE + TGA_FOOTER_SIZE);
    if (Total > High(NativeUInt)) or (Pl^.Ext and (Prefix + DataBytes > High(QM_ULONG))) then
      Exit(QMAPPIMGIO_TGA_ERROR_OVERFLOW);
    Written := NativeUInt(Total);
    if not WriteMode then Exit(0);
    if AllocOut <> QM_NULL then
    begin
      try GetMem(Own, Written);
      except Exit(QMAPPIMGIO_TGA_ERROR_OUT_OF_MEMORY); end;
      D := Own;
    end
    else
    begin
      if MemorySize < Written then Exit(QMAPPIMGIO_TGA_ERROR_BUFFER_TOO_SMALL);
      D := Memory;
    end;
    FillChar(D^, Written, 0);
    PutB(D, 0, 0);
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then PutB(D, 1, 1);
    PutB(D, 2, Byte(Pl^.ImageType));
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
    begin
      Put16(D, 3, 0); Put16(D, 5, Pl^.CMLen); PutB(D, 7, Byte(Pl^.CMEntryBits));
    end;
    Put16(D, 12, R^.Desc.Width); Put16(D, 14, R^.Desc.Height);
    PutB(D, 16, Byte(Pl^.Depth)); PutB(D, 17, Byte(Pl^.Descriptor));
    if Pl^.ColorType = QMAPPIMGIO_TGA_COLORTYPE_INDEXED then
    begin
      Dest := Pointer(NativeUInt(D) + TGA_HEADER_SIZE);
      for I := 0 to Pl^.CMLen - 1 do
      begin
        Res := 0;
        PutB(Dest, NativeUInt(I) * Pl^.CMEntryBytes, Byte(Pl^.Pal.Color[I]));
        PutB(Dest, NativeUInt(I) * Pl^.CMEntryBytes + 1, Byte(Pl^.Pal.Color[I] shr 8));
        PutB(Dest, NativeUInt(I) * Pl^.CMEntryBytes + 2, Byte(Pl^.Pal.Color[I] shr 16));
        if Pl^.CMEntryBytes = 4 then PutB(Dest, NativeUInt(I) * 4 + 3, Byte(Pl^.Pal.Color[I] shr 24));
      end;
    end;
    Dest := Pointer(NativeUInt(D) + NativeUInt(Prefix));
    FillChar(WriteSink, SizeOf(WriteSink), 0);
    WriteSink.Buf := Dest;
    WriteSink.Cap := DataBytes;
    for I := 0 to H - 1 do
    begin
      if Pl^.TopDown then Y := I else Y := H - 1 - I;
      Res := BuildRow(R, Pl, Y, Row);
      if Res < 0 then Exit(Res);
      if Pl^.RLE then RLERow(@WriteSink, Row, W, Pl^.SB)
      else Move(Row^, PByte(NativeUInt(Dest) + NativeUInt(I) * W * Pl^.SB)^, NativeUInt(W) * Pl^.SB);
    end;
    if Pl^.RLE and (WriteSink.Overflow or (WriteSink.Pos <> DataBytes)) then
      Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
    if Pl^.Ext then
    begin
      ExtOff := QM_ULONG(Prefix + DataBytes);
      Dest := Pointer(NativeUInt(D) + ExtOff);
      Put16(Dest, 0, TGA_EXT_SIZE);
      PutB(Dest, 469, Ord(' '));
      Put16(Dest, TGA_EXT_GAMMA, Pl^.GamN);
      Put16(Dest, TGA_EXT_GAMMA + 2, Pl^.GamD);
      PutB(Dest, TGA_EXT_ATTR, Byte(Pl^.AttrType));
      Dest := Pointer(NativeUInt(Dest) + TGA_EXT_SIZE);
      Put32(Dest, 0, ExtOff);
      Put32(Dest, 4, 0);
      Move(PQM_ACHAR(AnsiString('TRUEVISION-XFILE'))^, PByte(NativeUInt(Dest) + 8)^, 16);
      PutB(Dest, 24, Ord('.')); PutB(Dest, 25, 0);
    end;
    if AllocOut <> QM_NULL then begin AllocOut^ := Own; Own := QM_NULL; end;
    Result := 0;
  finally
    if Row <> QM_NULL then FreeMem(Row);
    if Pl  <> QM_NULL then FreeMem(Pl);
    if Own <> QM_NULL then FreeMem(Own);
  end;
end;

function QMAppImgIO_TGA_Image_SaveToMemory_GetSize(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  p_Options: PQMAPPIMGIO_TGA_SAVE_OPTIONS; p_Out_RequiredSize: PQM_SIZET): QM_RESULT stdcall;
var N: NativeUInt;
begin
  if (p_Image = QM_NULL) or (p_Out_RequiredSize = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  p_Out_RequiredSize^ := 0;
  Result := SaveCore(ImageRes(p_Image), p_Options, QM_NULL, 0, N, QM_NULL);
  if Result >= 0 then p_Out_RequiredSize^ := N;
end;

function QMAppImgIO_TGA_Image_SaveToMemory(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  p_Options: PQMAPPIMGIO_TGA_SAVE_OPTIONS; p_Memory: Pointer;
  MemorySize: QM_SIZET; p_Out_WrittenSize: PQM_SIZET): QM_RESULT stdcall;
var N: NativeUInt;
begin
  if p_Out_WrittenSize <> QM_NULL then p_Out_WrittenSize^ := 0;
  if (p_Image = QM_NULL) or (p_Memory = QM_NULL) or (p_Out_WrittenSize = QM_NULL) then
    Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  Result := SaveCore(ImageRes(p_Image), p_Options, p_Memory, MemorySize, N, QM_NULL);
  if Result >= 0 then p_Out_WrittenSize^ := N;
end;

function SaveFileCommon(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  p_Options: PQMAPPIMGIO_TGA_SAVE_OPTIONS; const FileName: string): QM_RESULT;
var N: NativeUInt; Buf: Pointer; S: TFileStream;
begin
  if p_Image = QM_NULL then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  (* encoded completely in memory first (once): invalid input never creates
     or truncates the destination file *)
  Buf := QM_NULL;
  Result := SaveCore(ImageRes(p_Image), p_Options, QM_NULL, 0, N, @Buf);
  if Result < 0 then Exit;
  try
    try
      S := TFileStream.Create(FileName, fmCreate);
    except
      Exit(QMAPPIMGIO_TGA_ERROR_IO);
    end;
    try
      try
        S.WriteBuffer(Buf^, N);
        Result := 0;
      except
        Result := QMAPPIMGIO_TGA_ERROR_IO;
      end;
    finally
      S.Free;
    end;
  finally
    FreeMem(Buf);
  end;
end;

function QMAppImgIO_TGA_Image_SaveToFile_A
    (
        p_Image     : PQMAPPIMGIO_TGA_IMAGE;
        p_Options   : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_FileName  : PQM_ACHAR): QM_RESULT stdcall;
begin
  if (p_Image = QM_NULL) or (p_FileName = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  Result := SaveFileCommon(p_Image, p_Options, string(AnsiString(p_FileName)));
end;

function QMAppImgIO_TGA_Image_SaveToFile_W
    (
        p_Image     : PQMAPPIMGIO_TGA_IMAGE;
        p_Options   : PQMAPPIMGIO_TGA_SAVE_OPTIONS;
        p_FileName  : PQM_WCHAR): QM_RESULT stdcall;
begin
  if (p_Image = QM_NULL) or (p_FileName = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_INVALID_ARGUMENT);
  Result := SaveFileCommon(p_Image, p_Options, string(p_FileName));
end;

function QMAppImgIO_TGA_Image_Desc_Get(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  p_Out_Desc: PQMAPPIMGIO_TGA_DESC): QM_RESULT stdcall;
begin
  if (p_Image = QM_NULL) or (p_Out_Desc = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_NULL_POINTER);
  p_Out_Desc^ := ImageRes(p_Image)^.Desc;
  Result := 0;
end;

function QMAppImgIO_TGA_Image_PixelsData_Get(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  StartPixel, PixelsCount: QM_ULONG; p_Out_PixelsData: Pointer): QM_RESULT stdcall;
var R: PTGAImageRes; Total, Count: UInt64; Sz: NativeUInt;
begin
  if (p_Image = QM_NULL) or (p_Out_PixelsData = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_NULL_POINTER);
  R := ImageRes(p_Image);
  Total := UInt64(R^.Desc.Width) * R^.Desc.Height;
  if StartPixel >= Total then Exit(QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE);
  if PixelsCount = 0 then Count := Total - StartPixel else Count := PixelsCount;
  if UInt64(StartPixel) + Count > Total then Exit(QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE);
  Sz := PixelSize(R^.Desc.Format);
  Move(PByte(NativeUInt(R^.Pixels) + NativeUInt(StartPixel) * Sz)^,
    p_Out_PixelsData^, NativeUInt(Count) * Sz);
  Result := 0;
end;

function QMAppImgIO_TGA_Image_PixelsData_Set(p_Image: PQMAPPIMGIO_TGA_IMAGE;
  StartPixel, PixelsCount: QM_ULONG; p_Src_PixelsData: Pointer): QM_RESULT stdcall;
var R: PTGAImageRes; Total, Count: UInt64; Sz: NativeUInt;
begin
  if (p_Image = QM_NULL) or (p_Src_PixelsData = QM_NULL) then Exit(QMAPPIMGIO_TGA_ERROR_NULL_POINTER);
  R := ImageRes(p_Image);
  Total := UInt64(R^.Desc.Width) * R^.Desc.Height;
  if StartPixel >= Total then Exit(QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE);
  if PixelsCount = 0 then Count := Total - StartPixel else Count := PixelsCount;
  if UInt64(StartPixel) + Count > Total then Exit(QMAPPIMGIO_TGA_ERROR_PIXEL_INDEX_OUT_OF_RANGE);
  Sz := PixelSize(R^.Desc.Format);
  Move(p_Src_PixelsData^, PByte(NativeUInt(R^.Pixels) + NativeUInt(StartPixel) * Sz)^,
    NativeUInt(Count) * Sz);
  Result := 0;
end;

end.

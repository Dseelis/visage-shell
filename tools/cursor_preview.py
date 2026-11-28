"""Render installed Xcursor images without opening an X server."""

from base64 import b64encode
import ctypes as C
from io import BytesIO


class CursorImage(C.Structure):
    _fields_ = [(name, C.c_uint32) for name in
                ("version", "size", "width", "height", "xhot", "yhot", "delay")]
    _fields_.append(("pixels", C.POINTER(C.c_uint32)))


def previews(themes, size):
    try:
        from PIL import Image
        library = C.CDLL("libXcursor.so.1")
    except (ImportError, OSError):
        return {}

    load = library.XcursorLibraryLoadImage
    load.argtypes = [C.c_char_p, C.c_char_p, C.c_int]
    load.restype = C.POINTER(CursorImage)
    destroy = library.XcursorImageDestroy
    destroy.argtypes = [C.POINTER(CursorImage)]
    destroy.restype = None

    def preview(theme, shape):
        handle = load(shape, theme.encode(), size)
        if not handle:
            return ""
        try:
            frame = handle.contents
            if not (0 < frame.width <= 256 and 0 < frame.height <= 256):
                return ""
            pixels = (frame.pixels[index] for index in range(frame.width * frame.height))
            rgba = bytes((pixel >> shift) & 255 for pixel in pixels for shift in (16, 8, 0, 24))
            image = Image.frombytes("RGBa", (frame.width, frame.height), rgba).convert("RGBA")
            png = BytesIO()
            image.save(png, "PNG")
            return "data:image/png;base64," + b64encode(png.getvalue()).decode("ascii")
        finally:
            destroy(handle)

    return {theme: [preview(theme, shape) for shape in (b"left_ptr", b"hand2", b"xterm")]
            for theme in themes}

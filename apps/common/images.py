"""Cleaning uploaded photos before they are stored."""

import io

from django.core.files.base import ContentFile
from django.utils.translation import gettext as _
from PIL import Image, ImageOps

from .exceptions import BusinessRuleError

MAX_SIDE = 1600


def clean_image(upload):
    """Returns a ContentFile with the picture only: upright, at most MAX_SIDE px, no metadata.

    Phones write the GPS position into every photo, so an uploaded original can reveal where
    someone lives.
    """
    upload.seek(0)
    out = io.BytesIO()
    try:
        with Image.open(upload) as img:
            img = ImageOps.exif_transpose(img)
            has_alpha = img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info)
            img = img.convert("RGBA" if has_alpha else "RGB")
            img.thumbnail((MAX_SIDE, MAX_SIDE))
            if has_alpha:
                img.save(out, format="PNG", optimize=True)
                ext = "png"
            else:
                img.save(out, format="JPEG", quality=85, optimize=True)
                ext = "jpg"
    except (OSError, SyntaxError, ValueError, Image.DecompressionBombError) as exc:
        # A cut-off or damaged file can pass the quick upload check and fail only when decoded.
        raise BusinessRuleError(_("Upload a valid image file.")) from exc
    return ContentFile(out.getvalue(), name=f"photo.{ext}")

import os
from pathlib import Path
from typing import Optional

from PIL import Image
import pytesseract

try:
    import easyocr
except Exception:
    easyocr = None


class OCRService:
    def __init__(self, engine: str = "easyocr") -> None:
        self.engine = engine.lower()
        self._reader = None

    def _get_reader(self):
        if self._reader is None and easyocr is not None:
            self._reader = easyocr.Reader(["en"], gpu=False)
        return self._reader

    def extract_text(self, image_path: str) -> str:
        if not Path(image_path).exists():
            return ""

        if self.engine == "easyocr" and easyocr is not None:
            reader = self._get_reader()
            result = reader.readtext(image_path, detail=0)
            text = " ".join(result).strip()
            if text:
                return text

        image = Image.open(image_path)
        return pytesseract.image_to_string(image).strip()


def save_upload(file_storage, upload_folder: str) -> Optional[str]:
    if not file_storage or not file_storage.filename:
        return None

    os.makedirs(upload_folder, exist_ok=True)
    safe_name = f"upload_{file_storage.filename.replace(' ', '_')}"
    path = os.path.join(upload_folder, safe_name)
    file_storage.save(path)
    return path

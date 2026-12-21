import sys
from pathlib import Path

import pymupdf

PDF_PATH = Path(__file__).parent / "documents" / "Brochure-EMSI.pdf"

# Usage : python test_extraction.py [numéro_de_page]   (par défaut : 4)
page_number = int(sys.argv[1]) if len(sys.argv) > 1 else 4

with pymupdf.open(PDF_PATH) as document:
    print("Nombre de pages :", len(document))
    page = document[page_number - 1]
    print(page.get_text(sort=True))

from backend import program
import pandas as pd
import os

base_folder = os.path.dirname(os.path.abspath(__file__))
pdf_folder = os.path.join(base_folder, "pdf files")

def pdf_converter(megrendeles_szam, megrendeles, darabszam):
    rows = []
    length = max(len(megrendeles), len(darabszam))
    for i in range(length):
        id_val = megrendeles[i] if i < len(megrendeles) else ""
        qty = darabszam[i] if i < len(darabszam) else ""
        rows.append({'id': id_val, 'darabszám': qty})

        df = pd.DataFrame(rows, columns=['id', 'darabszám'])
        # Ensure the output folder exists and save file there
        output_folder = os.path.join(base_folder, 'excel files')
        os.makedirs(output_folder, exist_ok=True)
        # sanitize filename to avoid invalid characters
        import re
        safe_name = re.sub(r'[\\/:*?"<>|]', '_', str(megrendeles_szam))
        out_path = os.path.join(output_folder, f"{safe_name}.xlsx")
        df.to_excel(out_path, index=False)
        print(out_path + " created.")

if not os.path.exists(pdf_folder):
    print("The folder 'pdf files' does not exist yet.")
else:
    pdf_count = len([f for f in os.listdir(pdf_folder) if f.lower().endswith(".pdf")])
    print(f"There are {pdf_count} PDF files in '{pdf_folder}'.")

    for filename in os.listdir(pdf_folder):
        if filename.lower().endswith(".pdf"):
            pdf_path = os.path.join(pdf_folder, filename)
            print(f"Processing file: {filename}")
            megrendeles_szam, megrendelés, darabszam = program(pdf_path)
            for i in range(len(megrendelés)):
                print(megrendelés[i], darabszam[i])
            pdf_converter(megrendeles_szam, megrendelés, darabszam)
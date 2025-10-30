from pdf2image import convert_from_path
import pytesseract
import pandas as pd


def excel (megrendeles_szam, megrendeles, darabszam):
    translate = pd.read_excel("Cikaszámok és ID-k.xlsx")
    cikkszamok = translate["Cikkszám"].tolist()

def program(pdf):
    megrendeles_szam = "PD-"
    pagesite = 0
    temp = ""
    rendelt_termekek = False
    cikszam = False
    megrendelés = []
    darabszam = []
    mennyiseg = False
    pages = convert_from_path(pdf)
    for page in pages:
        text = pytesseract.image_to_string(page, lang='hun')
        for i in text:
            if pagesite == 0 and len(megrendeles_szam) < 10 and i.isdigit(): 
                megrendeles_szam += i

            if temp == "Rendelt termékek":
                rendelt_termekek = True
                temp = ""
            elif temp == "Cikkszám":
                cikszam = True
                temp = ""
            

            if rendelt_termekek:

                if cikszam:
                    if i.isdigit():
                        temp += i
                    if i == "M":
                        cikszam = False
                        megrendelés.append(temp)
                        temp = ""
                        mennyiseg = True


                elif i == "C":
                    temp = "C"
                

                elif mennyiseg:
                    if i.isdigit():
                        temp += i
                    elif i == "b":
                        mennyiseg = False
                        darabszam.append(temp+" db")
                        temp = ""


                else:
                    temp += i

            elif i == "R":
                temp = "R"


            else:
                temp += i


            
        pagesite += 1

    print("Megrendelés száma: ", megrendeles_szam)
    return megrendeles_szam, megrendelés, darabszam

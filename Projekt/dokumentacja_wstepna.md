# Bazy danych I

Dokumentacja wstępna projektu. Semestr zimowy 2026/2027.

Temat: system obsługi basenu.

Na tym etapie są założenia (punkty 1-3 wzoru) oraz diagramy: DFD i ERD. Nazwy tabel i kolumn są bez polskich znaków, tak jak w SQL na laboratoriach.


# I. Projekt koncepcji, założenia

## 1. Temat projektu

System zarządzania bazą danych basenu.

Celem projektu jest stworzenie aplikacji bazodanowej (PostgreSQL + interfejs użytkownika) wspomagającej pracę basenu: dane klientów, sprzedaż i obsługę karnetów, rejestrację wejść, zapisy na zajęcia, rezerwacje torów oraz zatrudnienie i grafik pracowników (instruktorzy, ratownicy, osoby sprzątające, recepcja). System ma ułatwić pracę recepcji i dać możliwość generowania prostych raportów (obecność, popularność zajęć, sprzedaż karnetów, dyżury).

Zadania systemu:
- przechowywanie danych o klientach, karnetach, wejściach, zajęciach i pracownikach,
- obsługa zapisów na zajęcia oraz rezerwacji torów,
- prowadzenie zatrudnienia: stanowiska, dane pracowników, daty zatrudnienia, wynagrodzenia, grafik dyżurów,
- przypisywanie instruktorów do zajęć oraz dyżurów ratowników i osób sprzątających,
- kontrola limitu miejsc i ważności karnetu,
- generowanie raportów,
- logowanie użytkowników z różnymi poziomami dostępu (klient, recepcja, administrator).


## 2. Analiza wymagań użytkownika

Użytkownicy:
- klient – przegląda zajęcia i swoje karnety, zapisuje się na zajęcia, rezerwuje tor,
- pracownik recepcji – dodaje klientów, sprzedaje karnety, rejestruje wejścia,
- administrator – zarządza torami, pracownikami i zatrudnieniem, dyżurami, typami karnetów, zajęciami, kontami oraz raportami.

Wymagania funkcjonalne:
1. Dodawanie, edycja i przeglądanie danych klientów.
2. Definiowanie typów karnetów (np. open, 10 wejść, karnet na zajęcia) oraz sprzedaż karnetów klientom.
3. Rejestracja wejść na basen z kontrolą, czy karnet jest ważny i ma wolne wejścia.
4. Lista zajęć (np. aqua aerobik, nauka pływania) z instruktorem, terminem i limitem miejsc.
5. Zapisy klientów na zajęcia oraz wypisywanie się z zajęć.
6. Prowadzenie listy torów oraz rezerwacja torów na wybrany termin.
7. Prowadzenie listy pracowników i stanowisk (instruktor, ratownik, osoba sprzątająca, recepcja).
8. Dane zatrudnienia: data rozpoczęcia, ewentualnie data zakończenia, stanowisko, wynagrodzenie.
9. Przypisywanie instruktora do konkretnych zajęć (ze specjalizacją, np. nauka pływania / aqua).
10. Dyżury ratowników i osób sprzątających (dzień, godziny od-do, strefa / obszar).
11. Blokada wejścia, zapisu i rezerwacji przy braku wolnych miejsc albo nieważnym karnecie.
12. Raporty: aktywne karnety, wejścia w zadanym okresie, frekwencja na zajęciach, najpopularniejsze typy karnetów, zajętość torów, grafik dyżurów, zajęcia wg instruktora, lista aktualnie zatrudnionych.
13. Logowanie i ograniczenie operacji według roli.
14. Walidacja danych (daty, limity, spójność statusów).


## 3. Zaprojektowanie funkcji

Funkcje realizowane w bazie danych:

1. Zarządzanie klientami (dodawanie, edycja, przeglądanie).
2. Zarządzanie typami karnetów oraz sprzedanymi karnetami (data zakupu, data ważności, liczba wejść).
3. Rejestracja i przeglądanie wejść na basen.
4. Zarządzanie pracownikami, stanowiskami i zatrudnieniem (w tym wynagrodzenia).
5. Zarządzanie zajęciami z przypisanym instruktorem.
6. Zapisy na zajęcia i anulowanie zapisów.
7. Rezerwacje torów (utworzenie, anulowanie, przegląd zajętości).
8. Dyżury ratowników i osób sprzątających.
9. Po wejściu albo zapisie na zajęcia baza zmniejsza pozostałe wejścia na karnecie. Wolne miejsca na zajęciach wynikają z limitu i liczby zapisów (wyzwalacze).
10. Kontrola spójności: nie można wejść na nieważny karnet, nie można przekroczyć limitu miejsc na zajęciach ani zarezerwować zajętego toru; dyżury tego samego pracownika nie mogą się nachodzić.
11. Widoki i raporty z funkcjami agregującymi (np. liczba wejść wg dnia, frekwencja zajęć z HAVING, liczba dyżurów pracownika w miesiącu, ile zajęć prowadzi dany instruktor, ilu pracowników na danym stanowisku).
12. Autoryzacja: konta użytkowników i role (klient / recepcja / administrator) z różnym dostępem do danych i operacji.


# II. Projekt diagramów

## 4. Diagram przepływu danych (DFD)

Na zewnątrz systemu są: klient, recepcja i administrator.

Diagram kontekstu: jeden proces (system basenu).
- klient: zapis, rezerwacja → system; zajecia, potwierdzenie ← system
- recepcja: klient, karnet, wejscie → system; potwierdzenie, decyzja ← system
- administrator: kadry, dyzury → system; raport ← system

Poziom 0 – procesy (jak na rysunku 2):
1.0 klienci i karnety – recepcja (także typy karnetów / cennik w tej części systemu),
2.0 wejscia – recepcja,
3.0 zajecia i zapisy – klient (terminy zajęć w tej części systemu),
4.0 rezerwacje torow – klient,
5.0 kadry – administrator (zatrudnienie, dyżury),
6.0 raporty – administrator (bierze dane z D1–D6 do raportu).

Rozbicie kontekstu: sprzedaż/klienci → 1.0, wejścia → 2.0, zapis na zajęcia → 3.0, rezerwacja → 4.0, kadry/dyżury → 5.0, raport → 6.0.

Dane w systemie a encje z ERD:
- D1 klienci → `klient`
- D2 karnety → `karnet`, `typ_karnetu`
- D3 wejscia → `wejscie`
- D4 zajecia/zapisy → `zajecia`, `typ_zajec`, `zapis`
- D5 rezerwacje → `rezerwacja`, `tor`
- D6 kadry → `pracownik`, `stanowisko`, `zatrudnienie`, `dyzur`, `specjalizacja`

`konto` jest na ERD (logowanie), na DFD nie wydzielam osobnego magazynu.

Rysunek 1. Diagram kontekstu.

![DFD kontekst](dfd_kontekst.png)

Rysunek 2. DFD, poziom 0.

![DFD poziom 0](dfd_poziom0.png)


## 5. Encje i atrybuty

typ_karnetu (słownik)

```
id_typ_karnetu   PK
nazwa
cena
liczba_wejsc
waznosc_dni
rodzaj
```

`rodzaj`: open / wejscia / zajecia. Przy open `liczba_wejsc` jest pusta.

karnet

```
id_karnet          PK
id_klient          FK
id_typ_karnetu     FK
data_zakupu
data_waznosci
pozostalo_wejsc
```

`pozostalo_wejsc` puste przy open; przy pakiecie maleje przy wejściu lub zapisie na zajęcia.

klient

```
id_klient        PK
imie
nazwisko
telefon
email
data_urodzenia
```

wejscie

```
id_wejscie     PK
id_karnet      FK
data_wejscia
```

Klient wynika z karnetu, nie ma osobnego FK.

typ_zajec (słownik)

```
id_typ_zajec   PK
nazwa
```

zajecia

```
id_zajecia       PK
id_typ_zajec     FK
id_pracownik     FK
data_zajec
godzina_od
godzina_do
limit_miejsc
```

`id_pracownik` – instruktor prowadzący dany termin.

zapis (encja asocjacyjna)

```
id_zapis       PK
id_karnet      FK
id_zajecia     FK
data_zapisu
status
```

Rozbija związek n-m karnet–zajęcia. `status`: zapisany / anulowany.

tor

```
id_tor    PK
numer
rodzaj
```

rezerwacja

```
id_rezerwacja      PK
id_tor             FK
id_karnet          FK
data_rezerwacji
godzina_od
godzina_do
status
```

stanowisko (słownik)

```
id_stanowisko   PK
nazwa
```

pracownik

```
id_pracownik   PK
imie
nazwisko
telefon
email
```

zatrudnienie

```
id_zatrudnienie      PK
id_pracownik         FK
id_stanowisko        FK
data_rozpoczecia
data_zakonczenia
wynagrodzenie
```

Pusta `data_zakonczenia` = nadal zatrudniony.

specjalizacja (encja asocjacyjna)

```
id_pracownik    PK, FK
id_typ_zajec    PK, FK
```

Rozbija związek n-m pracownik–typ_zajec (jakie typy zajęć może prowadzić instruktor).

dyzur

```
id_dyzur         PK
id_pracownik     FK
data_dyzuru
godzina_od
godzina_do
strefa
```

konto

```
id_konto        PK
login
haslo
rola
id_klient       FK
id_pracownik    FK
```

`rola`: klient / recepcja / administrator. Wypełnione jest jedno z FK: albo klient, albo pracownik.


## 6. Związki i diagram ERD

Po wyeliminowaniu związków wiele-do-wielu (przez `zapis` i `specjalizacja`) zostają głównie 1-n. Konto jest opcjonalne (0-1) względem klienta i pracownika.

```
typ_karnetu  1 -- n  karnet
klient       1 -- n  karnet
karnet       1 -- n  wejscie
karnet       1 -- n  zapis
zajecia      1 -- n  zapis
typ_zajec    1 -- n  zajecia
pracownik    1 -- n  zajecia
pracownik    1 -- n  specjalizacja
typ_zajec    1 -- n  specjalizacja
tor          1 -- n  rezerwacja
karnet       1 -- n  rezerwacja
pracownik    1 -- n  zatrudnienie
stanowisko   1 -- n  zatrudnienie
pracownik    1 -- n  dyzur
klient       0..1 -- 0..1  konto
pracownik    0..1 -- 0..1  konto
```

Rysunek 3. Diagram ERD.

![ERD](DIAGRAM_ERD_II.png)

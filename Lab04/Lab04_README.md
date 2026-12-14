# Lab04 — funkcje agregujące i złączenia

Źródło: [db1-lab04.php](https://view.fis.agh.edu.pl/staff/antek/db1-labs/db1-lab04.php) (ver. BD1.2026.10.25.003)

Na labie 2–3 uczyliśmy się DDL/DML i relacji 1-N / N-M. Tu dokładamy dwie rzeczy: **jak policzyć coś z wielu wierszy naraz** (COUNT, SUM, AVG…) oraz **jak łączyć tabele sensownie** (JOIN zamiast samego przecinka w FROM).

Przykłady lecą na bazie **KURS**, ale po update: w `uczest_kurs` doszły kolumny `oplata` i `ocena`.

## 0. Co trzeba mieć w bazie przed labem

Skrypt `kurs_update.sql` robi dwie rzeczy:

```sql
alter table uczest_kurs add oplata decimal(8,2);
alter table uczest_kurs add ocena decimal(5,2);
```

potem masę `UPDATE` ustawiającego opłatę i ocenę dla konkretnej pary (kurs, uczestnik), np.:

```sql
update uczest_kurs set (oplata, ocena) = (500., 3)
where id_kurs=1 and id_uczest=1;
```

Po tym update masz w `uczest_kurs` **74 wiersze z wypełnioną opłatą** (zgodnie ze skryptem z labów). Na tych liczbach poniżej pokażę wyniki „na piechotę”, żeby było widać, co SQL robi.

---

## 1. Pełne SELECT — kolejność klauzul

Ważne nie tylko „co znaczy”, ale **w jakiej kolejności to się wykonuje w głowie**:

```text
SELECT   kolumny / wyrażenia / funkcje
FROM     tabele
WHERE    filtr wierszy (przed grupowaniem)
GROUP BY na czym grupujemy
HAVING   filtr grup (po agregacji)
ORDER BY sort wyniku
```

Szybka intuicja:

- `WHERE` — wyrzucamy pojedyncze wiersze *zanim* je pogrupujemy
- `GROUP BY` — pakujemy wiersze w „wiadra” o tej samej wartości
- `HAVING` — wyrzucamy całe wiadra, które nie spełniają warunku na agregacie (np. `COUNT(*) > 3`)
- `ORDER BY` — dopiero na końcu układamy wynik

`WHERE count(*) > 3` **nie zadziała** — bo `WHERE` nie widzi jeszcze wyniku `COUNT`. Do tego jest `HAVING`.

---

## 2. Funkcje agregujące

Agregat bierze **wiele wierszy** i zwraca **jedną wartość** (na całą tabelę albo na grupę).

| funkcja | co robi |
|---------|---------|
| `COUNT(*)` | ile wierszy |
| `SUM(x)` | suma wartości w kolumnie |
| `AVG(x)` | średnia |
| `MIN(x)` / `MAX(x)` | najmniejsza / największa |

### Bez GROUP BY — jedna liczba na całą tabelę

```sql
SELECT COUNT(*) FROM uczestnik;
```

→ ile osób jest w tabeli uczestników (nie „ile zapisów na kursy”).

```sql
SELECT SUM(oplata) FROM uczest_kurs;
```

Z danych labowych: suma wszystkich wpłat = **50950**.

```sql
SELECT AVG(oplata) FROM uczest_kurs;
```

50950 / 74 ≈ **688.51**.

```sql
SELECT MAX(oplata) FROM uczest_kurs;  -- 900
SELECT MIN(oplata) FROM uczest_kurs;  -- 500
```

To są ceny z update: hiszpański 2 = 900, angielski 1 = 500.

### Z GROUP BY — jedna liczba *na każdą grupę*

Chcesz wiedzieć nie „ile jest wszystkich wpłat”, tylko „ile razy pojawia się każda kwota”:

```sql
SELECT oplata, COUNT(*)
FROM uczest_kurs
GROUP BY oplata;
```

SQL robi tak:

1. bierze wszystkie wiersze `uczest_kurs`
2. dzieli je na grupy po wartości `oplata`
3. w każdej grupie liczy wiersze

Z danych labowych wychodzi mniej więcej:

```text
oplata | count
  500  |  13
  600  |  14
  650  |   7
  700  |  15
  800  |  12
  850  |   6
  900  |   7
```

Ile osób na każdym kursie:

```sql
SELECT id_kurs, COUNT(*)
FROM uczest_kurs
GROUP BY id_kurs
ORDER BY 1;
```

`ORDER BY 1` = sortuj po pierwszej kolumnie wyniku (`id_kurs`).
Np. kurs 1 ma 8 osób, kurs 2 ma 5, itd.

### Agregat + join „po staremu” (przecinek w FROM)

Lista: nazwisko + ile kursów zrobiła ta osoba:

```sql
SELECT nazwisko, count(*)
FROM uczest_kurs, uczestnik
WHERE id_uczest = id_uczestnik
GROUP BY nazwisko
ORDER BY 1;
```

Co się dzieje:

1. `FROM a, b WHERE a.x = b.y` to klasyczne równoważączenie (jak INNER JOIN)
2. dostajesz wiersze „uczestnik × jego zapisy”
3. `GROUP BY nazwisko` pakuje po nazwisku
4. `count(*)` liczy zapisy w każdym worku

### HAVING — filtr po wyniku agregacji

Osoby na **co najmniej 4 kursach**, od największej liczby, potem alfabetycznie:

```sql
SELECT nazwisko, count(*)
FROM uczest_kurs, uczestnik
WHERE id_uczest = id_uczestnik
GROUP BY nazwisko
HAVING count(*) > 3
ORDER BY 2 DESC, 1;
```

Krok po kroku:

1. złączenie uczestnik ↔ uczest_kurs
2. grupowanie po nazwisku
3. `HAVING count(*) > 3` zostawia tylko grupy z liczbą kursów ≥ 4
4. `ORDER BY 2 DESC, 1` — najpierw po count malejąco, potem po nazwisku rosnąco

Z samych update’ów (id uczestników z ≥4 kursami): id 18 i 24 mają po 5 kursów, id 1,2,3,5,8,22 po 4. Nazwiska dojdą z tabeli `uczestnik`.

**Pułapka:** w `SELECT` przy `GROUP BY` możesz mieć albo kolumny z `GROUP BY`, albo agregaty. Nie wrzucaj luźnego `imie` bez grupowania / agregacji — Postgres to zwykle wywali.

---

## 3. Złączenia (JOIN)

### Po co JOIN, skoro był przecinek?

`FROM a, b WHERE ...` też łączy, ale:

- łatwo zapomnieć warunek → przypadkiem dostajesz **iloczyn kartezjański** (każdy z każdym)
- nie da się wygodnie zrobić LEFT/RIGHT/FULL (zostawianie wierszy bez pary)

`JOIN ... ON ...` jest czytelniejszy i umie złączenia zewnętrzne.

### INNER JOIN — tylko pasujące pary

```text
Kurs          Kurs_opis
id_kurs=1  →  id_nazwa=1 "Angielski 1"
id_kurs=2  →  id_nazwa=1 "Angielski 1"
...
```

Zostają tylko wiersze, gdzie klucz się zgadza. Brak pary = wiersz wypada.

```sql
SELECT Kurs.id_kurs, Kurs.id_grupa, Kurs_opis.opis
FROM Kurs
INNER JOIN Kurs_opis ON Kurs.id_nazwa = Kurs_opis.id_nazwa;
```

Więcej tabel naraz (uczestnik na kursie z opisem):

```sql
SELECT Uczestnik.nazwisko, Uczestnik.imie,
       Kurs_opis.opis, Kurs.id_kurs, Kurs.id_grupa
FROM Kurs
JOIN uczest_kurs ON Kurs.id_kurs = uczest_kurs.id_kurs
JOIN Uczestnik   ON Uczestnik.id_uczestnik = uczest_kurs.id_uczest
JOIN Kurs_opis   ON Kurs.id_nazwa = Kurs_opis.id_nazwa;
```

Każdy `JOIN` dokleja kolejną tabelę po kluczu. Bez `uczest_kurs` nie połączysz uczestnika z kursem (to jest tabela łącząca N-M z lab03).

`JOIN` bez słowa = to samo co `INNER JOIN`.

### LEFT OUTER JOIN — bierz wszystko z lewej

Najpierw jak INNER, potem **doklej wiersze z lewej tabeli, które nie mają pary**. Po prawej stronie wtedy `NULL`.

Przykład z labu: wszyscy wykładowcy + ich kursy (albo NULL, jak ktoś nic nie prowadzi):

```sql
SELECT w.nazwisko, w.imie, ko.opis
FROM wykladowca w
LEFT JOIN wykl_kurs wk ON w.id_wykladowca = wk.id_wykl
LEFT JOIN kurs k USING (id_kurs)
LEFT JOIN kurs_opis ko USING (id_nazwa)
ORDER BY w.nazwisko;
```

`USING (id_kurs)` = skrót od `ON a.id_kurs = b.id_kurs`, gdy kolumna ma tę samą nazwę.

### RIGHT OUTER JOIN — wszystko z prawej

Odwrotnie: najpierw pasujące pary, potem wiersze z **prawej** bez pary (lewa strona = NULL).

```sql
SELECT w.nazwisko, w.imie, ko.opis
FROM wykladowca w
RIGHT JOIN wykl_kurs wk ON w.id_wykladowca = wk.id_wykl
RIGHT JOIN kurs k USING (id_kurs)
RIGHT JOIN kurs_opis ko USING (id_nazwa)
ORDER BY ko.opis;
```

W praktyce większość ludzi woli pisać `LEFT JOIN` i odwracać kolejność tabel, zamiast `RIGHT`. Działa to samo, mniej mylące.

### FULL OUTER JOIN — obie strony

Pasujące pary + sieroty z lewej + sieroty z prawej. Brakujące pola = NULL.

```sql
SELECT w.nazwisko, w.imie, ko.opis
FROM wykladowca w
FULL JOIN wykl_kurs wk ON w.id_wykladowca = wk.id_wykl
FULL JOIN kurs k USING (id_kurs)
FULL JOIN kurs_opis ko USING (id_nazwa)
ORDER BY w.nazwisko, ko.opis;
```

### OUTER JOIN + szukanie „dziur” przez IS NULL

To jest klasyczny trik na labach/egzaminach.

**Wykładowcy bez żadnego kursu** (LEFT + NULL po prawej):

```sql
SELECT nazwisko, imie
FROM wykladowca w
LEFT JOIN wykl_kurs wk ON w.id_wykladowca = wk.id_wykl
WHERE wk.id_wykl IS NULL
ORDER BY 1;
```

Dlaczego działa: INNER by ich wyrzucił. LEFT ich zostawia z `wk.* = NULL`. Filtr `IS NULL` zostawia tylko te „puste” pary.

**Opisy kursów, do których nie ma żadnego kursu** (RIGHT + NULL po lewej):

```sql
SELECT opis
FROM kurs k
RIGHT JOIN kurs_opis ko ON k.id_nazwa = ko.id_nazwa
WHERE k.id_nazwa IS NULL;
```

**„Coś niepasującego z którejkolwiek strony”** (FULL + NULL):

```sql
SELECT w.nazwisko, w.imie, ko.opis
FROM wykladowca w
FULL JOIN wykl_kurs wk ON w.id_wykladowca = wk.id_wykl
FULL JOIN kurs k USING (id_kurs)
FULL JOIN kurs_opis ko ON k.id_nazwa = ko.id_nazwa
WHERE wk.id_kurs IS NULL OR wk.id_wykl IS NULL;
```

Czyli: albo brak powiązania wykładowca z kursem, albo „dziura” w drugiej stronę.

---

## 4. Iloczyn kartezjański vs JOIN

Jeśli napiszesz:

```sql
SELECT * FROM wykladowca, kurs;
```

bez warunku, dostajesz **każdy wykładowca × każdy kurs**. To jest CROSS JOIN / iloczyn kartezjański. Czasem potrzebne świadomie, najczęściej to bug (zapomniany warunek złączenia).

Porównanie na skróty:

- `INNER` — tylko wspólne
- `LEFT` — lewa cała + dopasowania z prawej
- `RIGHT` — prawa cała + dopasowania z lewej
- `FULL` — obie całe
- `CROSS` — wszystko ze wszystkim

---

## 5. Jak to ogarnąć na zajęciach / przy zadaniach

1. Najpierw sprawdź, czy w `uczest_kurs` są już `oplata` i `ocena` (`\d uczest_kurs` w psql).
2. Agregaty ćwicz od najprostszych: `COUNT(*)` → `GROUP BY` → `HAVING`.
3. Przy JOIN rysuj sobie strzałki między kluczami (jak na ERD z rys.1).
4. Jak szukasz „kogoś bez X”, prawie zawsze: `LEFT JOIN` + `WHERE prawa.klucz IS NULL`.
5. Pamiętaj kolejność: WHERE przed grupą, HAVING po grupie.

---

## Self-check

Spróbuj bez ściągi (wyniki poniżej możesz porównać z sekcją 2):

1. Ile wynosi `SUM(oplata)` i `AVG(oplata)` po `kurs_update.sql`?
2. Napisz zapytanie: liczba zapisów dla każdej kwoty `oplata`. Ile jest wpłat po 700?
3. Czym różni się `WHERE` od `HAVING`? Podaj przykład, gdzie `WHERE` się nie da.
4. Napisz INNER JOIN: nazwisko uczestnika + opis kursu (przez `uczest_kurs` i `kurs` / `kurs_opis`).
5. Jak znaleźć wykładowców, którzy nie prowadzą żadnego kursu?
6. Co zwróci `FROM a, b` bez `WHERE` / `JOIN`?

Odpowiedzi kontrolne: (1) 50950 i ~688.51; (2) 15 wpłat po 700; (5) LEFT JOIN `wykl_kurs` + `WHERE wk.id_wykl IS NULL`.

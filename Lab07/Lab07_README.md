# Lab07 — procedury składowane, PL/pgSQL

Źródło: [db1-lab07.php](https://view.fis.agh.edu.pl/staff/antek/db1-labs/db1-lab07.php) (ver. BD1.2026.11.15.002)

Do tej pory w SQL pisałaś pojedyncze zapytania. Tu idziemy o krok dalej: **wrzucasz logikę do bazy** jako funkcję, którą potem wołasz jak `SELECT nazwa(...)`. Możesz to zrobić zwykłym SQL-em albo językiem proceduralnym **PL/pgSQL** (zmienne, IF, pętle, kursory, RAISE).

Przykłady lecą na bazie **KURS** (schema `kurs`).

## 0. Po co to w ogóle

Wyobraź sobie, że 10 razy piszesz to samo złączenie „uczestnicy danego kursu”. Lepiej zrobić funkcję `sql1(id_kursu)` i wołać ją wszędzie. Plus: w PL/pgSQL możesz dodać walidację, pętle, dynamiczne SQL — rzeczy, których samotny SELECT nie ogarnie wygodnie.

W PostgreSQL funkcje robi się głównie w:

- **SQL** — ciało to jedno (lub kilka) zapytań; proste, szybkie
- **PL/pgSQL** — prawdziwy „programik” w bazie: DECLARE, BEGIN/END, IF, LOOP…
- (opcjonalnie C / Perl / Python — biblioteki zewnętrzne; na labie nie ruszamy)

---

## 1. Szkielet CREATE FUNCTION

```sql
CREATE FUNCTION nazwa ([typ_danych [, ...]])
  RETURNS typ_wyniku
  AS definicja
  LANGUAGE nazwa_jezyka;
```

Co znaczą kawałki:

- `nazwa(...)` — nazwa + typy argumentów (typy wchodzą w „podpis” funkcji; `DROP` też ich wymaga)
- `RETURNS` — co wraca: `integer`, `text`, `SETOF uczestnik`, `TABLE (...)` itd.
- `AS $$ ... $$` — ciało; `$$` to delimiter (żeby w środku nie walczyć z cudzysłowami)
- `LANGUAGE sql` albo `LANGUAGE plpgsql`

Często piszesz `CREATE OR REPLACE FUNCTION` — jak funkcja już istnieje, nadpiszesz ją zamiast dostawać błąd.

### Przydatne komendy (psql / SQL)

```sql
\df                                          -- lista funkcji użytkownika (psql)
SELECT prosrc FROM pg_proc WHERE proname='nazwa_funkcji';  -- źródło funkcji
DROP FUNCTION nazwa_funkcji([lista typów]);  -- np. DROP FUNCTION sql1(int);
```

Uwaga z labów: w skrypcie jest literówka `CREATE OR REPLASE` — prawidłowo jest **REPLACE**.

---

## 2. Funkcje w czystym SQL

Tu ciało to po prostu SELECT. Brak zmiennych, brak IF — baza odpala zapytanie i zwraca wynik.

### 2.1. `sql1` — uczestnicy kursu (parametr)

```sql
CREATE OR REPLACE FUNCTION sql1 ( ikurs int )
RETURNS SETOF uczestnik AS
$$
    SELECT u.id_uczestnik, u.nazwisko, u.imie
         FROM uczestnik u JOIN uczest_kurs uk ON u.id_uczestnik = uk.id_uczest
         WHERE uk.id_kurs = ikurs;
$$
LANGUAGE SQL;
```

Krok po kroku:

1. Argument `ikurs int` — ID kursu, który Cię interesuje.
2. `RETURNS SETOF uczestnik` — **zbiór wierszy** o strukturze jak tabela `uczestnik` (nie jeden wiersz).
3. W środku zwykły JOIN: uczestnik ↔ uczest_kurs, filtr `id_kurs = ikurs`.
4. `LANGUAGE SQL` — to nie jest plpgsql.

Jak wołać:

```sql
SELECT sql1(1);        -- jedna kolumna typu „rekord” (cały wiersz w komórce)
SELECT * FROM sql1(1); -- rozbite na kolumny — zwykle tego chcesz
DROP FUNCTION sql1(int);
```

Różnica `SELECT f()` vs `SELECT * FROM f()`: przy `SETOF` / `TABLE` prawie zawsze bierzesz `FROM`, żeby dostać normalną tabelkę.

### 2.2. `sql2a` vs `sql2b` — SETOF ma znaczenie

```sql
-- zwraca JEDEN wiersz typu uczestnik
CREATE OR REPLACE FUNCTION sql2a ( int, int )
RETURNS uczestnik AS
$$
   SELECT * FROM uczestnik WHERE id_uczestnik IN ( $1, $2 );
$$
LANGUAGE SQL;

-- zwraca ZBIÓR wierszy
CREATE OR REPLACE FUNCTION sql2b ( int, int )
RETURNS SETOF uczestnik AS
$$
   SELECT * FROM uczestnik WHERE id_uczestnik IN ( $1, $2 );
$$
LANGUAGE SQL;
```

`$1`, `$2` to pozycyjne argumenty (pierwszy int, drugi int) — w SQL-owych funkcjach tak się do nich odwołujesz, gdy nie nazwałeś parametrów.

| wersja | RETURNS | co się dzieje przy 2 pasujących wierszach |
|--------|---------|-------------------------------------------|
| `sql2a` | `uczestnik` | bierze **jeden** wiersz (resztę „gubi” / zachowanie jak przy skalarnym SELECT INTO) |
| `sql2b` | `SETOF uczestnik` | zwraca **oba** wiersze |

Test:

```sql
SELECT * FROM sql2a(1,2);
SELECT * FROM sql2b(1,2);
```

Moral: jak wynik może mieć wiele wierszy → `SETOF` albo `TABLE (...)`.

---

## 3. Pierwsze funkcje w PL/pgSQL

PL/pgSQL = bloki `DECLARE` / `BEGIN` / `END`, zmienne, przypisania `:=`, `RETURN`.

### 3.1. `fun1` — dodawanie dwóch liczb

```sql
CREATE FUNCTION fun1 (m integer, n integer)
RETURNS integer AS
$$
  BEGIN
    RETURN m + n;
  END;
$$
LANGUAGE plpgsql;
```

Najprostszy możliwy program: weź `m` i `n`, zwróć sumę. `$$` otwiera i zamyka ciało; `LANGUAGE plpgsql` mówi silnikowi, jakim językiem to czytać.

```sql
SELECT fun1(3, 5);  -- 8
```

### 3.2. `fun2` — nazwisko po id (`%TYPE`)

```sql
CREATE OR REPLACE FUNCTION fun2 ( int ) RETURNS text AS
$$
  DECLARE
     iducz ALIAS FOR $1;
     name uczestnik.nazwisko%TYPE;
  BEGIN
     SELECT INTO name nazwisko FROM uczestnik
         WHERE id_uczestnik = iducz ;
     RETURN name;
  END;
$$ LANGUAGE 'plpgsql';
```

Co tu jest nowego:

1. `ALIAS FOR $1` — nadajesz pierwszemu argumentowi nazwę `iducz` (zamiast pisać `$1`).
2. `uczestnik.nazwisko%TYPE` — typ zmiennej **taki sam jak kolumna** `nazwisko`. Jak ktoś zmieni typ kolumny w tabeli, zmienna „podąży” za tym.
3. `SELECT INTO name ...` — wynik SELECT-a ląduje w zmiennej, nie na ekranie.
4. `RETURN name` — funkcja zwraca tekst (nazwisko).

```sql
SELECT fun2(1);  -- nazwisko uczestnika o id=1
```

### 3.3. `fun2a` — cały wiersz (`%ROWTYPE`)

```sql
CREATE OR REPLACE FUNCTION fun2a ( int )
RETURNS text AS
$$
  DECLARE
     iducz ALIAS FOR $1;
     name uczestnik%ROWTYPE;
  BEGIN
     SELECT * INTO name FROM uczestnik
         WHERE id_uczestnik = iducz ;
     RETURN name.imie || ' ' || name.nazwisko;
  END;
$$ LANGUAGE 'plpgsql';
```

`%ROWTYPE` = zmienna-rekord o polach jak cała tabela `uczestnik`. Potem sięgasz `name.imie`, `name.nazwisko`. `||` skleja stringi.

```sql
SELECT fun2a(1);  -- np. 'Jan Kowalski'
```

### 3.4. `fun2b` — typ `RECORD`

```sql
CREATE OR REPLACE FUNCTION fun2b ( int )
RETURNS text AS
$$
  DECLARE
     iducz ALIAS FOR $1;
     name RECORD;
  BEGIN
     SELECT  imie, nazwisko INTO name FROM uczestnik
         WHERE id_uczestnik = iducz ;
     RETURN name.imie || ' ' || name.nazwisko;
  END;
$$ LANGUAGE 'plpgsql';
```

`RECORD` to „elastyczny” rekord — struktura ustala się dopiero przy `SELECT INTO`. Nie musisz wiązać z konkretną tabelą. Różnica vs `%ROWTYPE`:

| | `%ROWTYPE` | `RECORD` |
|---|---|---|
| skąd struktura | zdefiniowana z góry (tabela) | z zapytania w runtime |
| SELECT * | naturalne | też OK, ale zwykle bierzesz wybrane kolumny |
| bezpieczeństwo typów | sztywniejsze | luźniejsze |

W praktyce na labie obie wersje robią to samo dla tego przykładu.

---

## 4. Obsługa błędów — RAISE

`RAISE` wysyła komunikat do klienta / logów. Poziomy (od „info” do „wywal transakcję”):

```sql
DO $$
BEGIN
  RAISE INFO 'information message %', now() ;
  RAISE LOG 'log message %', now();
  RAISE DEBUG 'debug message %', now();
  RAISE WARNING 'warning message %', now();
  RAISE NOTICE 'notice message %', now();
END $$;
```

`DO $$ ... $$` = anonimowy blok (odpalasz raz, bez CREATE FUNCTION). `%` to placeholder — wstawiasz wartość po przecinku (jak w printf).

Co zwykle widzisz w psql: `NOTICE`, `WARNING`, `INFO` (zależnie od ustawień klienta). `EXCEPTION` przerywa wykonanie.

### HINT i SQLSTATE

```sql
DO $$
DECLARE
  test text := '[błędna wartość]' ;
BEGIN
  RAISE EXCEPTION 'Błędne dane: %', test
    USING HINT = 'Podpowiedź dla użytkownika';
END $$;
```

Dostajesz wyjątek + podpowiedź HINT (użyteczne w aplikacjach / logach).

```sql
DO $$
BEGIN
  RAISE SQLSTATE '00200' ;
END $$;
```

Wysyłasz konkretny kod błędu PostgreSQL (lista w dokumentacji „Error Codes”).

### `fun4` — brak uczestnika = EXCEPTION

```sql
CREATE OR REPLACE FUNCTION fun4 (iducz int) RETURNS text AS $$
DECLARE
    rec_uczestnik uczestnik%ROWTYPE;
BEGIN
    SELECT INTO rec_uczestnik *  FROM uczestnik WHERE id_uczestnik = iducz;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Uczestnik % nie jest w bazie', iducz;
    END IF;
    RETURN  rec_uczestnik.imie || ' ' || rec_uczestnik.nazwisko;
END;
$$
LANGUAGE 'plpgsql';
```

Przepływ:

1. Próbujesz wczytać uczestnika do `rec_uczestnik`.
2. Po `SELECT INTO` specjalna flaga `FOUND` mówi, czy coś znalazło.
3. `IF NOT FOUND` → `RAISE EXCEPTION` — funkcja się wywala z komunikatem.
4. Jak jest rekord → sklejasz imię i nazwisko i zwracasz.

```sql
SELECT fun4(1);     -- OK, imię + nazwisko
SELECT fun4(99999); -- ERROR: Uczestnik 99999 nie jest w bazie
```

To jest wzorzec „waliduj wejście w bazie, nie ufaj że id istnieje”.

---

## 5. Pętle w PL/pgSQL

Trzy konstrukcje, ten sam efekt „wypisz 1..10”:

### LOOP + EXIT WHEN

```sql
DO $$
DECLARE
  i INTEGER := 0;
BEGIN
  LOOP
    EXIT WHEN i>9;
    i := i + 1;
    RAISE NOTICE 'i: %',i;
  END LOOP;
END; $$ ;
```

Nieskończona pętla z wyjściem, gdy warunek. Tu: wychodzisz gdy `i>9`, ale najpierw robisz `i := i+1`, więc NOTICE leci dla 1..10.

### WHILE

```sql
DO $$
DECLARE
  i INTEGER := 0;
BEGIN
  WHILE i < 10 LOOP
    i := i + 1;
    RAISE NOTICE 'i: %',i;
  END LOOP;
END; $$;
```

Warunek sprawdzany na wejściu do obrotu. Czytelniejsze, gdy wiesz „dopóki”.

### FOR (zakres liczb)

```sql
DO $$
BEGIN
  FOR i IN 1..10 LOOP
    RAISE NOTICE 'i: %',i;
  END LOOP;
END; $$;
```

`i` jest lokalne w pętli; nie musisz deklarować w `DECLARE` (w tym przykładzie). Najwygodniejsze do „od–do”.

---

## 6. Pętle na danych z KURS

### 6.1. `fun3` — RETURN QUERY + TABLE

```sql
CREATE OR REPLACE FUNCTION fun3 (p_pattern VARCHAR)
 RETURNS TABLE ( im VARCHAR, naz VARCHAR ) AS
$$
BEGIN
 RETURN QUERY
   SELECT imie, nazwisko FROM uczestnik WHERE nazwisko LIKE p_pattern ;
END;
$$ LANGUAGE 'plpgsql';
```

- `RETURNS TABLE (im ..., naz ...)` — wynik to tabelka z nazwanymi kolumnami `im`, `naz`.
- `RETURN QUERY SELECT ...` — „weź wynik tego SELECT-a i oddaj go jako wynik funkcji” (bez ręcznej pętli).

```sql
SELECT * FROM fun3('F%');  -- nazwiska zaczynające się na F
```

### 6.2. `fun3a` — FOR po rekordach + RETURN NEXT

```sql
CREATE OR REPLACE FUNCTION fun3a (p_pattern VARCHAR)
 RETURNS TABLE ( im VARCHAR, naz VARCHAR ) AS
$$
DECLARE
    var_r RECORD;
BEGIN
 FOR var_r IN (SELECT imie, nazwisko FROM uczestnik
                      WHERE nazwisko LIKE p_pattern )
 LOOP
        im  := var_r.imie ;
        naz := upper(var_r.nazwisko);
        RETURN NEXT;
 END LOOP;
END;
$$  LANGUAGE 'plpgsql';
```

Tu już ręcznie:

1. `FOR var_r IN (SELECT ...)` — każdy wiersz zapytania ląduje w `var_r`.
2. Przypisujesz do kolumn wynikowych `im`, `naz` (to są zmienne wynikowe z `RETURNS TABLE`).
3. `naz := upper(...)` — nazwisko wielkimi literami (po to ta wersja vs `fun3`).
4. `RETURN NEXT` — „dopisz ten wiersz do wyniku i jedź dalej” (nie kończy funkcji).

```sql
SELECT * FROM fun3a('F%');
```

Kiedy `RETURN QUERY`, a kiedy pętla + `RETURN NEXT`?  
Prosty SELECT bez obróbki → `RETURN QUERY`. Jak musisz coś zmienić / policzyć / warunkować wiersz po wierszu → pętla.

### 6.3. `fun3b` — dynamiczne SQL (EXECUTE ... USING)

```sql
CREATE OR REPLACE FUNCTION fun3b ( sort_type char(1), n INTEGER )
RETURNS TABLE ( im VARCHAR, naz VARCHAR, opis VARCHAR ) AS
$$
DECLARE
    rec RECORD;
    query text;
BEGIN
    query := 'SELECT u.imie, u.nazwisko, ko.opis FROM uczestnik u JOIN uczest_kurs uk ON u.id_uczestnik=uk.id_uczest
                                                                  JOIN kurs k USING ( id_kurs )
                                                                  JOIN kurs_opis ko ON k.id_nazwa = ko.id_kurs ';
   IF sort_type = 'U' THEN
      query := query || 'ORDER BY u.nazwisko, ko.opis ';
   ELSIF sort_type = 'G' THEN
      query := query || 'ORDER BY ko.opis, u.nazwisko ';
   ELSE
      RAISE EXCEPTION 'Niepoprawny typ sortowania %s', sort_type;
   END IF;

   query := query || ' LIMIT $1';

   FOR rec IN EXECUTE query USING n
      LOOP
        im   := rec.imie   ;
        naz  := rec.nazwisko  ;
        opis := rec.opis ;
        RETURN NEXT;
   END LOOP;

END;
$$ LANGUAGE plpgsql;
```

Po kolei:

1. Składasz string `query` z JOINami uczestnik → kurs → opis kursu.
2. `sort_type = 'U'` → sort nazwisko, opis; `'G'` → opis, nazwisko; cokolwiek innego → EXCEPTION.
3. Doklejasz `LIMIT $1` — `$1` to placeholder pod `USING`, nie argument funkcji.
4. `EXECUTE query USING n` — uruchamia string jako SQL i podstawia `n` pod `$1` (bezpieczniej niż sklejać liczbę w string).
5. Pętla po wynikach + `RETURN NEXT`.

```sql
SELECT * FROM fun3b('U', 5);  -- 5 wierszy, sort po nazwisku
SELECT * FROM fun3b('G', 5);  -- 5 wierszy, sort po opisie kursu
SELECT * FROM fun3b('X', 5);  -- błąd: niepoprawny typ sortowania
```

Uwaga: w `RAISE` jest `'%s'` — w PL/pgSQL placeholder to zwykle samo `%`, nie `%s` (jak w C). Na labie tak jest w przykładzie; przy własnym kodzie używaj `'%'`.

---

## 7. Kursory

Kursor = „wskaźnik” na wynik zapytania: OPEN → FETCH wiersz po wierszu → CLOSE.

### `fun5` — sklejanie nazwisk pasujących do wzorca

```sql
CREATE OR REPLACE FUNCTION fun5 (stext text) RETURNS text AS
$$
DECLARE
  records TEXT DEFAULT '';
  rec_uczestnik   RECORD;
  cur_uczestnicy CURSOR FOR SELECT * FROM uczestnik ;
  id INTEGER;
BEGIN
   id := 0 ;
   OPEN cur_uczestnicy ;
   LOOP
      FETCH cur_uczestnicy INTO rec_uczestnik;
      EXIT WHEN NOT FOUND;

      IF rec_uczestnik.nazwisko LIKE stext AND id != 0 THEN
         records := records || ',' || rec_uczestnik.nazwisko || ':' || rec_uczestnik.imie;
      END IF;
      IF rec_uczestnik.nazwisko LIKE stext AND id = 0 THEN
         records := rec_uczestnik.nazwisko || ':' || rec_uczestnik.imie;
         id := 1 ;
      END IF;

   END LOOP;
   CLOSE cur_uczestnicy ;
   RETURN records;
END;
$$ LANGUAGE plpgsql;
```

Przepływ:

1. Deklarujesz kursor `cur_uczestnicy` nad `SELECT * FROM uczestnik`.
2. `OPEN` — start odczytu.
3. W pętli `FETCH ... INTO` — jeden wiersz do `rec_uczestnik`.
4. `EXIT WHEN NOT FOUND` — koniec danych.
5. Flaga `id` pilnuje przecinka: pierwszy match idzie bez przecinka z przodu, kolejne z `,`.
6. Format wyniku: `Nazwisko:Imie,Nazwisko2:Imie2,...`
7. `CLOSE` + `RETURN records`.

```sql
SELECT fun5('F%');
-- coś w stylu: Fajkowski:Piotr,Filar:Anna  (zależnie od danych)
```

Na nowszym Postgresie często wystarczy `FOR rec IN SELECT ...` (jak w `fun3a`) i nie musisz ręcznie OPEN/FETCH/CLOSE. Kursory są ważne, gdy chcesz pełną kontrolę (np. UPDATE WHERE CURRENT OF — na tym labie nie ma).

---

## 8. Mapa: kiedy czego użyć

| Chcesz… | Sięgaj po… |
|---------|------------|
| Prosty SELECT z parametrem | funkcja `LANGUAGE SQL` + `SETOF` / `TABLE` |
| Zmienne, IF, walidacja | PL/pgSQL |
| Oddać wynik SELECT-a 1:1 | `RETURN QUERY` |
| Przerobić każdy wiersz | `FOR ... LOOP` + `RETURN NEXT` |
| Sort/SQL zależne od parametru | sklejanie `query` + `EXECUTE ... USING` |
| Jawny odczyt wiersz po wierszu | kursor OPEN/FETCH/CLOSE |
| „Nie ma takiego id” | `IF NOT FOUND` + `RAISE EXCEPTION` |

---

## 9. Składanie tego w głowie (checklist przed zadaniem)

1. Ustaw schema: `SET search_path TO kurs;` (albo kwalifikuj `kurs.tabela`).
2. Zdecyduj język: czysty SQL vs plpgsql.
3. Zdecyduj typ wyniku: skalar / `SETOF tabela` / `TABLE (kolumny)`.
4. Jak wiele wierszy z obróbką → pętla + `RETURN NEXT`; bez obróbki → `RETURN QUERY`.
5. Po `CREATE` testuj: `SELECT * FROM nazwa(...);` albo `SELECT nazwa(...);` dla skalara.
6. Jak coś nie gra: `\df`, `SELECT prosrc FROM pg_proc WHERE proname='...'`.
7. Drop z pełnym podpisem typów: `DROP FUNCTION fun3b(char, int);`

---

## Self-check

1. Jaka jest różnica między `RETURNS uczestnik` a `RETURNS SETOF uczestnik`? Co zwróci każda wersja dla dwóch pasujących id?
2. Napisz z pamięci szkielet funkcji plpgsql, która bierze `id int` i zwraca `text` (imię + nazwisko), z `IF NOT FOUND` + EXCEPTION.
3. W `fun3a` po co jest `RETURN NEXT`, a nie samo `RETURN`?
4. W `fun3b` co robi `EXECUTE query USING n` i dlaczego `LIMIT $1` jest w stringu, a nie `LIMIT n`?
5. W kursorze `fun5`: w jakiej kolejności muszą wystąpić OPEN, FETCH, CLOSE? Co się stanie, jak zapomnisz CLOSE?
6. Kiedy wybrałabyś `%TYPE`, `%ROWTYPE`, a kiedy `RECORD`?

Jak chcesz, mogę w tym samym stylu rozłożyć Twoje rozwiązania z `lab07.txt` (równanie kwadratowe, `lista_obec` itd.) linijkami.

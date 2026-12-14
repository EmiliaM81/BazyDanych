-- Funkcja zwracająca stabelaryzowane wartości funkcji.

-- W ramach tego punktu należy opracować funkcję, która zwraca tablicę z wynikami dla funkcji kwadratowej y = ax2 + bx + c. 
-- Parametrami wejściowymi dla funkcji są współczynniki a, b i c, wartość początkowa zmiennej x od której tablicujemy funkcję,
-- wartość przyrostu zmiennej x i na koniec wartość reprezentująca liczbę rekordów w tablicy. Tablica wynikowa zawiera trzy wartości: 
-- liczbę porządkową kolejnego rekordu oraz wartości zmiennej x i wyliczonej zmiennej y.

-- > select * from equ_tables(1,2,1,1,1,10);
--  i  | x  |  y
-- ----+----+-----
--   1 |  1 |   4
--   2 |  2 |   9
--   3 |  3 |  16
--   4 |  4 |  25
--   5 |  5 |  36
--   6 |  6 |  49
--   7 |  7 |  64
--   8 |  8 |  81
--   9 |  9 | 100
--  10 | 10 | 121
-- (10 wierszy)

CREATE OR REPLACE FUNCTION equ_tables(a numeric, b numeric, c numeric, x0 numeric, dx numeric, n int)
RETURNS TABLE (i int, x numeric, y numeric) AS
$$
DECLARE
  k int;
  xv numeric;
BEGIN
  FOR k IN 1..n LOOP
    i := k;
    xv := x0 + (k - 1) * dx;
    x := xv;
    y := a * xv * xv + b * xv + c;
    RETURN NEXT;
  END LOOP;
END;
$$ LANGUAGE plpgsql;


SELECT * FROM equ_tables(1,2,1,1,1,10);

-- Funkcja rozwiązująca równanie kwadratowe.

-- W ramach funkcji należy znaleźć pierwiastki równania kwadratowego. Danymi do funkcji są wartości współczynników równania kwadratowego. Funkcja zwraca pierwiastki w polu tekstowym i w ramach polecenia RAISE INFO wartość wyznacznika i typu zwróconych pierwiastków równania.

-- > select equ_solve(1,10,1);

-- INFORMACJA:  DELTA = 96
-- INFORMACJA:  Rozwiazanie posiada dwa rzeczywiste pierwiastki
-- INFORMACJA:  x1 = -0.101020514433644
-- INFORMACJA:  x2 = -9.89897948556636
--                       equ_solve
-- ------------------------------------------------------
--  (x1 = -0.101020514433644 ),(x2 = -9.89897948556636 )
-- (1 wiersz)
-- > select equ_solve(1,10,1);
-- INFORMACJA:  DELTA = 96
-- INFORMACJA:  Rozwiazanie posiada dwa rzeczywiste pierwiastki
-- INFORMACJA:  x1 = -0.101020514433644
-- INFORMACJA:  x2 = -9.89897948556636
--                       equ_solve
-- ------------------------------------------------------
--  (x1 = -0.101020514433644 ),(x2 = -9.89897948556636 )
-- (1 wiersz)
-- > select equ_solve(10,5,1);
-- INFORMACJA:  DELTA = -15
-- INFORMACJA:  Rozwiazanie w dziedzinie liczb zespolonych
-- INFORMACJA:  x1 = -0.25 + 0.193649167310371i
-- INFORMACJA:  x2 = -0.25 - 0.193649167310371i
--                                equ_solve
-- -----------------------------------------------------------------------
--  (x1 = -0.25 + 0.193649167310371i ),(x2 = -0.25 - 0.193649167310371i )
-- (1 wiersz)


CREATE OR REPLACE FUNCTION equ_solve(a numeric, b numeric, c numeric)
RETURNS text AS
$$
DECLARE
  delta numeric;
  x1 numeric;
  x2 numeric;
  re numeric;
  im numeric;
  wynik text;
BEGIN
  delta := b * b - 4 * a * c;
  RAISE INFO 'DELTA = %', delta;

  IF delta > 0 THEN
    RAISE INFO 'Rozwiazanie posiada dwa rzeczywiste pierwiastki';
    x1 := (-b + sqrt(delta)) /(2 * a);
    x2 := (-b - sqrt(delta)) / (2*a);
    RAISE INFO 'x1 = %', x1;
    RAISE INFO 'x2 = %', x2;
    wynik := '(x1 = ' || x1 || ' ),(x2 = ' || x2 || ' )';

  ELSIF delta = 0 THEN
    RAISE INFO 'Rozwiazanie posiada jeden rzeczywisty pierwiastek';
    x1 := -b / (2 * a);
    RAISE INFO 'x1 = %', x1;
    wynik := '(x1 = ' || x1 || ' )';

  ELSE
    RAISE INFO 'Rozwiazanie w dziedzinie liczb zespolonych';
    re := -b / (2 * a);
    im := sqrt(-delta) / (2 * a);
    RAISE INFO 'x1 = % + %i', re, im;
    RAISE INFO 'x2 = % - %i', re, im;
    wynik := '(x1 = ' || re || ' + ' || im || 'i ),(x2 = ' || re || ' - ' || im || 'i )';
  END IF;

  RETURN wynik;
END;
$$ LANGUAGE plpgsql;


SELECT equ_solve(1,10,1);
SELECT equ_solve(10,5,1);


-- Funkcja zwracająca listę wykładowców z którymi ma zajęcia uczestnik.
-- W ramach tego punktu należy opracować funkcję zwracającą listę wykładowców 
-- z którymi wybrany uczestnik ma zajęcia. Parametrem wejściowym jest 
-- identyfikator wybranego uczestnika.

-- > select * from  uczest_wykladowca(1);

--  w_nazwisko  | w_imie
-- -------------+--------
--  Szymczak    | Marcin
--  Szczepański | Maciej
-- (2 wiersze)

CREATE OR REPLACE FUNCTION uczest_wykladowca(iducz int)
RETURNS TABLE (w_nazwisko varchar(30), w_imie varchar(30)) AS
$$
BEGIN 
    RETURN QUERY
        SELECT DISTINCT w.nazwisko, w.imie
        FROM kurs.uczest_kurs uk
        JOIN wykl_kurs wk ON uk.id_kurs = wk.is_kurs
        JOIN wykladowca w ON wk.id_wykl = w.id_wykladowca
        WHERE uk.id_uczest = iducz
        ORDER BY 1,2;
END;
$$ LANGUAGE plpgsql;


SELECT * FROM uczest_wykladowca(1);






-- Funkcja zwracająca listę kursów na których jest wybrany uczestnik.
-- Należy opracować funkcję zwracającą listę kursów na których zapisany 
-- jest wybrany uczestnik. Parametrem wejściowym jest identyfikator uczestnika.

-- > select * from  uczest_kurs(1);

--            z_opis
-- ----------------------------
--  Język angielski, stopień 1
--  Język angielski, stopień 2
--  Język angielski, stopień 3
--  Język angielski, stopień 4
-- (4 wiersze)

CREATE OR REPLACE FUNCTION uczest_kurs(iducz int)
RETURNS TABLE (z_opis varchar(30)) AS
$$
BEGIN
  RETURN QUERY
    SELECT ko.opis
    FROM kurs.uczest_kurs uk
    JOIN kurs k ON uk.id_kurs = k.id_kurs
    JOIN kurs_opis ko ON k.id_nazwa = ko.id_nazwa
    WHERE uk.id_uczest = iducz
    ORDER BY k.id_kurs;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM uczest_kurs(1);





-- Funkcja zwracająca obecność uczestników na wybranym kursie.
-- W ramach funkcji należy opracować funkcję zwracającą kwerendę krzyżową 
-- prezentującą obecność uczestników kursu na wybranej grupie zajęciowej. 
-- Danymi do funkcji są numer kursu a wynikiem tabela obecności na zajęciach. 
-- Baza danych rozszerzona o dwie tabele prezentowane na lab.6.

-- > select * from lista_obec(1);

--  s_nazwisko  |  s_imie  | z1| z2| z3| z4| z5| z6| z7| z8| z9|z10|sum
-- -------------+----------+---+---+---+---+---+---+---+---+---+---+---
--  Flisikowski | Jan      | 0 | 1 | 1 | 1 | 0 | 1 | 1 | 1 | 0 | 1 |  7
--  Głowala     | Paweł    | 0 | 1 | 0 | 1 | 0 | 1 | 1 | 1 | 1 | 0 |  6
--  Iwanowicz   | Grzegorz | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 10
--  Kotulski    | Marek    | 1 | 1 | 0 | 1 | 1 | 0 | 1 | 1 | 1 | 1 |  8
--  Łaski       | Michał   | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 0 | 1 | 1 |  9
--  Płochocki   | Piotr    | 1 | 0 | 1 | 1 | 1 | 0 | 1 | 1 | 1 | 1 |  8
--  Straszewski | Józef    | 1 | 1 | 1 | 1 | 1 | 0 | 1 | 1 | 0 | 1 |  8
--  Sztuka      | Stanisław| 1 | 1 | 1 | 0 | 1 | 1 | 1 | 1 | 1 | 1 |  9
-- (8 wierszy)





CREATE OR REPLACE FUNCTION lista_obec(idk int)
RETURNS TABLE (
  s_nazwisko varchar(30),
  s_imie varchar(30),
  z1 int, z2 int, z3 int, z4 int, z5 int,
  z6 int, z7 int, z8 int, z9 int, z10 int,
  sum int
) AS
























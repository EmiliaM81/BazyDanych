SET SEARCH_PATH TO kurs;

-- 1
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


-- 2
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


-- 3
CREATE OR REPLACE FUNCTION uczest_wykladowca(iducz int)
RETURNS TABLE (w_nazwisko varchar(30), w_imie varchar(30)) AS
$$
BEGIN
  RETURN QUERY
    SELECT DISTINCT w.nazwisko, w.imie
    FROM kurs.uczest_kurs uk
    JOIN wykl_kurs wk ON uk.id_kurs = wk.id_kurs
    JOIN wykladowca w ON wk.id_wykl = w.id_wykladowca
    WHERE uk.id_uczest = iducz
    ORDER BY 1, 2;
END;
$$ LANGUAGE plpgsql;


SELECT * FROM uczest_wykladowca(1);


-- 4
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



-- 5
CREATE OR REPLACE FUNCTION lista_obec(idk int)
RETURNS TABLE (
  s_nazwisko varchar(30),
  s_imie varchar(30),
  z1 int, z2 int, z3 int, z4 int, z5 int,
  z6 int, z7 int, z8 int, z9 int, z10 int,
  sum int
) AS
$$
BEGIN
  RETURN QUERY
    SELECT u.nazwisko, u.imie,
      SUM(CASE WHEN uz.id_zaj = 1 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 2 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 3 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 4 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 5 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 6 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 7 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 8 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 9 THEN uz.obec ELSE 0 END)::int,
      SUM(CASE WHEN uz.id_zaj = 10 THEN uz.obec ELSE 0 END)::int,
      SUM(uz.obec)::int
    FROM uczest_zaj uz
    JOIN uczestnik u ON uz.id_uczest = u.id_uczestnik
    WHERE uz.id_kurs = idk
    GROUP BY u.id_uczestnik, u.nazwisko, u.imie
    ORDER BY u.nazwisko, u.imie;
END;
$$ LANGUAGE plpgsql;


SELECT * FROM lista_obec(1);

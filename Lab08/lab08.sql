SET search_path TO kurs;


ALTER TABLE kurs ADD max_uczest INT;

UPDATE kurs SET max_uczest = 10;

DROP FUNCTION dodaj_uczestnika(integer,integer);

CREATE OR REPLACE FUNCTION dodaj_uczestnika(in_uczestnik INT, in_kurs INT)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    ile_osob INT;
    max_osob INT;
BEGIN
    IF EXISTS (
        SELECT 1
        FROM uczest_kurs
        WHERE id_uczest = in_uczestnik
          AND id_kurs = in_kurs
    ) THEN
        RETURN 1;
    END IF;

    SELECT max_uczest INTO max_osob
    FROM kurs
    WHERE id_kurs = in_kurs
    FOR UPDATE;

    SELECT COUNT(*) INTO ile_osob
    FROM uczest_kurs
    WHERE id_kurs = in_kurs;

    IF ile_osob >= max_osob THEN
        RETURN 2;
    END IF;

    INSERT INTO uczest_kurs (id_uczest, id_kurs)
    VALUES (in_uczestnik, in_kurs);

    INSERT INTO uczest_zaj (id_uczest, id_kurs, id_zaj)
    SELECT in_uczestnik, in_kurs, id_zaj
    FROM zajecia
    WHERE id_kurs = in_kurs;

    RETURN 0;
END;
$$;

SELECT dodaj_uczestnika(1, 1);
SELECT dodaj_uczestnika(2, 1);
SELECT dodaj_uczestnika(3, 1);
SELECT dodaj_uczestnika(4, 1);
SELECT dodaj_uczestnika(5, 1);
SELECT dodaj_uczestnika(6, 1);
SELECT dodaj_uczestnika(7, 1);
SELECT dodaj_uczestnika(8, 1);
SELECT dodaj_uczestnika(9, 1);
SELECT dodaj_uczestnika(10, 1);

SELECT dodaj_uczestnika(12, 3);
SELECT dodaj_uczestnika(7, 2);

SELECT * FROM uczest_kurs;





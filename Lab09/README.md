# Lab09 - Embedded SQL, SELECT -> JSON

Zrodlo: https://view.fis.agh.edu.pl/staff/antek/db1-labs/db1-lab09.php

Funkcja `sql_to_json()` bierze dowolne zapytanie i zwraca wynik jako JSON
(tablica obiektow, klucze = nazwy kolumn). Dane do bazy ustawiasz w `main`.

Kompilacja na Pascalu:

```
ecpg sql_to_json.pqc
gcc -g -I/usr/include/postgresql sql_to_json.c -o sql_to_json -lecpg
./sql_to_json
```

Do dowolnego SELECT uzywa SQL DESCRIPTOR (NAME / DATA / INDICATOR),
bo z gory nie wiadomo ile jest kolumn.

-- schemat bazy basenu (tabele + PK/FK)
-- bez FK DBeaver nie narysuje linii na ERD

CREATE SCHEMA IF NOT EXISTS basen;
SET search_path TO basen;

CREATE TABLE klient (
    id_klient       SERIAL PRIMARY KEY,
    imie            VARCHAR(50)  NOT NULL,
    nazwisko        VARCHAR(50)  NOT NULL,
    telefon         VARCHAR(20),
    email           VARCHAR(100),
    data_urodzenia  DATE
);

CREATE TABLE typ_karnetu (
    id_typ_karnetu  SERIAL PRIMARY KEY,
    nazwa           VARCHAR(50)  NOT NULL,
    cena            NUMERIC(8,2) NOT NULL,
    liczba_wejsc    INT,
    waznosc_dni     INT          NOT NULL,
    rodzaj          VARCHAR(20)  NOT NULL
);

CREATE TABLE karnet (
    id_karnet       SERIAL PRIMARY KEY,
    id_klient       INT NOT NULL REFERENCES klient(id_klient),
    id_typ_karnetu  INT NOT NULL REFERENCES typ_karnetu(id_typ_karnetu),
    data_zakupu     DATE NOT NULL,
    data_waznosci   DATE NOT NULL,
    pozostalo_wejsc INT
);

CREATE TABLE wejscie (
    id_wejscie    SERIAL PRIMARY KEY,
    id_karnet     INT NOT NULL REFERENCES karnet(id_karnet),
    data_wejscia  TIMESTAMP NOT NULL
);

CREATE TABLE typ_zajec (
    id_typ_zajec  SERIAL PRIMARY KEY,
    nazwa         VARCHAR(50) NOT NULL
);

CREATE TABLE stanowisko (
    id_stanowisko  SERIAL PRIMARY KEY,
    nazwa          VARCHAR(50) NOT NULL
);

CREATE TABLE pracownik (
    id_pracownik  SERIAL PRIMARY KEY,
    imie          VARCHAR(50) NOT NULL,
    nazwisko      VARCHAR(50) NOT NULL,
    telefon       VARCHAR(20),
    email         VARCHAR(100)
);

CREATE TABLE zajecia (
    id_zajecia    SERIAL PRIMARY KEY,
    id_typ_zajec  INT NOT NULL REFERENCES typ_zajec(id_typ_zajec),
    id_pracownik  INT NOT NULL REFERENCES pracownik(id_pracownik),
    data_zajec    DATE NOT NULL,
    godzina_od    TIME NOT NULL,
    godzina_do    TIME NOT NULL,
    limit_miejsc  INT NOT NULL
);

CREATE TABLE zapis (
    id_zapis     SERIAL PRIMARY KEY,
    id_karnet    INT NOT NULL REFERENCES karnet(id_karnet),
    id_zajecia   INT NOT NULL REFERENCES zajecia(id_zajecia),
    data_zapisu  TIMESTAMP NOT NULL,
    status       VARCHAR(20) NOT NULL
);

CREATE TABLE tor (
    id_tor  SERIAL PRIMARY KEY,
    numer   INT NOT NULL UNIQUE,
    rodzaj  VARCHAR(20) NOT NULL
);

CREATE TABLE rezerwacja (
    id_rezerwacja    SERIAL PRIMARY KEY,
    id_tor           INT NOT NULL REFERENCES tor(id_tor),
    id_karnet        INT NOT NULL REFERENCES karnet(id_karnet),
    data_rezerwacji  DATE NOT NULL,
    godzina_od       TIME NOT NULL,
    godzina_do       TIME NOT NULL,
    status           VARCHAR(20) NOT NULL
);

CREATE TABLE zatrudnienie (
    id_zatrudnienie   SERIAL PRIMARY KEY,
    id_pracownik      INT NOT NULL REFERENCES pracownik(id_pracownik),
    id_stanowisko     INT NOT NULL REFERENCES stanowisko(id_stanowisko),
    data_rozpoczecia  DATE NOT NULL,
    data_zakonczenia  DATE,
    wynagrodzenie     NUMERIC(10,2) NOT NULL
);

CREATE TABLE specjalizacja (
    id_pracownik  INT NOT NULL REFERENCES pracownik(id_pracownik),
    id_typ_zajec  INT NOT NULL REFERENCES typ_zajec(id_typ_zajec),
    PRIMARY KEY (id_pracownik, id_typ_zajec)
);

CREATE TABLE dyzur (
    id_dyzur      SERIAL PRIMARY KEY,
    id_pracownik  INT NOT NULL REFERENCES pracownik(id_pracownik),
    data_dyzuru   DATE NOT NULL,
    godzina_od    TIME NOT NULL,
    godzina_do    TIME NOT NULL,
    strefa        VARCHAR(30) NOT NULL
);

CREATE TABLE konto (
    id_konto      SERIAL PRIMARY KEY,
    login         VARCHAR(50) NOT NULL UNIQUE,
    haslo         VARCHAR(100) NOT NULL,
    rola          VARCHAR(20) NOT NULL,
    id_klient     INT REFERENCES klient(id_klient),
    id_pracownik  INT REFERENCES pracownik(id_pracownik)
);

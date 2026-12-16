import java.sql.*;
import java.util.Scanner;


public class Kurs {
  static Connection c;
  static Scanner sc = new Scanner(System.in);

  public static void main(String[] args) {
    try {

      c = DriverManager.getConnection(
          "jdbc:postgresql://localhost:5432/u4wojtowicze",
          "u4wojtowicze",
          "haslo");
      System.out.println("Polaczenie z baza danych OK ! ");

      int wybor;
      do {
        System.out.println();
        System.out.println("1 - lista tabel");
        System.out.println("2 - SELECT");
        System.out.println("3 - INSERT");
        System.out.println("4 - UPDATE");
        System.out.println("5 - DELETE");
        System.out.println("0 - koniec");
        System.out.print("wybor: ");
        wybor = Integer.parseInt(sc.nextLine());

        if (wybor == 1)
          listaTabel();
        else if (wybor >= 2 && wybor <= 5) {
          System.out.print("tabela: ");
          String tabela = sc.nextLine().trim();
          if (wybor == 2) select(tabela);
          if (wybor == 3) insert(tabela);
          if (wybor == 4) update(tabela);
          if (wybor == 5) delete(tabela);
        }
      } while (wybor != 0);

      c.close();
      System.out.println("koniec");
    } catch (Exception e) {
      System.out.println("Blad: " + e.getMessage());
    }
  }


  static void listaTabel() throws SQLException {
    DatabaseMetaData md = c.getMetaData();
    String[] types = {"TABLE"};
    ResultSet rs = md.getTables(null, "kurs", "%", types);
    System.out.println("tabele:");
    while (rs.next())
      System.out.println("  " + rs.getString(3));
    rs.close();
  }


  static void select(String tabela) throws SQLException {
    PreparedStatement pst = c.prepareStatement(
        "SELECT * FROM kurs." + tabela,
        ResultSet.TYPE_SCROLL_SENSITIVE, ResultSet.CONCUR_UPDATABLE);
    ResultSet rs = pst.executeQuery();
    ResultSetMetaData md = rs.getMetaData();
    int n = md.getColumnCount();
    for (int i = 1; i <= n; i++) {
      System.out.print(md.getColumnName(i));
      if (i < n) System.out.print(" | ");
    }
    System.out.println();
    while (rs.next()) {
      for (int i = 1; i <= n; i++) {
        System.out.print(rs.getString(i));
        if (i < n) System.out.print(" | ");
      }
      System.out.println();
    }
    rs.close();
    pst.close();
  }


  static void insert(String tabela) throws SQLException {
    PreparedStatement tmp = c.prepareStatement(
        "SELECT * FROM kurs." + tabela + " WHERE 1=0");
    ResultSet rs = tmp.executeQuery();
    ResultSetMetaData md = rs.getMetaData();
    int n = md.getColumnCount();
    String cols = "";
    String q = "";
    for (int i = 1; i <= n; i++) {
      if (i > 1) { cols += ", "; q += ", "; }
      cols += md.getColumnName(i);
      q += "?";
    }
    rs.close();
    tmp.close();

    PreparedStatement pst = c.prepareStatement(
        "INSERT INTO kurs." + tabela + " (" + cols + ") VALUES (" + q + ")");
    for (int i = 1; i <= n; i++) {
      System.out.print(md.getColumnName(i) + ": ");
      ustaw(pst, i, md.getColumnType(i), sc.nextLine());
    }
    int rows = pst.executeUpdate();
    System.out.println("INSERT - ilosc dodanych rekordow: " + rows);
    pst.close();
  }

  static void update(String tabela) throws SQLException {
    System.out.print("kolumna do zmiany: ");
    String kol = sc.nextLine().trim();
    System.out.print("nowa wartosc: ");
    String nowa = sc.nextLine();
    System.out.print("kolumna WHERE: ");
    String wkol = sc.nextLine().trim();
    System.out.print("wartosc WHERE: ");
    String wval = sc.nextLine();

    PreparedStatement pst = c.prepareStatement(
        "UPDATE kurs." + tabela + " SET " + kol + "=? WHERE " + wkol + "=?");
    ustawWartosc(pst, 1, nowa);
    ustawWartosc(pst, 2, wval);
    int rows = pst.executeUpdate();
    System.out.println("UPDATE - zmienionych rekordow: " + rows);
    pst.close();
  }

  static void delete(String tabela) throws SQLException {
    System.out.print("kolumna WHERE: ");
    String wkol = sc.nextLine().trim();
    System.out.print("wartosc WHERE: ");
    String wval = sc.nextLine();

    PreparedStatement pst = c.prepareStatement(
        "DELETE FROM kurs." + tabela + " WHERE " + wkol + "=?");
    ustawWartosc(pst, 1, wval);
    int rows = pst.executeUpdate();
    System.out.println("DELETE - usunietych rekordow: " + rows);
    pst.close();
  }


  static void ustaw(PreparedStatement pst, int i, int typ, String v)
      throws SQLException {
    if (typ == Types.INTEGER || typ == Types.SMALLINT || typ == Types.BIGINT)
      pst.setInt(i, Integer.parseInt(v));
    else if (typ == Types.NUMERIC || typ == Types.DECIMAL
          || typ == Types.DOUBLE || typ == Types.REAL || typ == Types.FLOAT)
      pst.setDouble(i, Double.parseDouble(v));
    else
      pst.setString(i, v);
  }


  static void ustawWartosc(PreparedStatement pst, int i, String v)
      throws SQLException {
    try { pst.setInt(i, Integer.parseInt(v)); }
    catch (NumberFormatException e) { pst.setString(i, v); }
  }
}

#include <iostream>
#include <libpq-fe.h>

int main() {
    // Простая проверка подключения
    std::cout << "PostgreSQL client version: " << PQlibVersion() << std::endl;

    // Пример строки подключения
    const char* conninfo = "host=localhost port=5432 dbname=postgres user=postgres password=qwerty";

    PGconn* conn = PQconnectdb(conninfo);

    if (PQstatus(conn) != CONNECTION_OK) {
        std::cerr << "Connection failed: " << PQerrorMessage(conn) << std::endl;
        PQfinish(conn);
        return 1;
    }

    std::cout << "Connected to PostgreSQL successfully!" << std::endl;

    // Выполняем простой запрос
    PGresult* res = PQexec(conn, "SELECT version();");

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        std::cerr << "Query failed: " << PQerrorMessage(conn) << std::endl;
    }
    else {
        std::cout << "PostgreSQL version: " << PQgetvalue(res, 0, 0) << std::endl;
    }

    PQclear(res);
    PQfinish(conn);
    return 0;
}
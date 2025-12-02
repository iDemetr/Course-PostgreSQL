// CMakeProject1.cpp: определяет точку входа для приложения.
//

#include "CMakeProject1.h"

using namespace std;

// ====================================================================================================================

// Функция для проверки SQL инъекции
bool has_sql_injection(const string& input) {
    // Паттерны SQL инъекций
    regex sql_pattern(R"((\b(SELECT|INSERT|UPDATE|DELETE|DROP|UNION|OR\s+1=1|;|\-\-)\b)|(['";\\]))",
        regex_constants::icase);
    return regex_search(input, sql_pattern);
}

// Функция поиска студентов по группе с защитой от инъекций
void find_students_by_group(PGconn* conn, const string& group_name) {
    if (has_sql_injection(group_name)) {
        cout << "Обнаружена попытка SQL инъекции!" << endl;
        return;
    }

    // Параметризованный запрос
    const char* paramValues[1];
    paramValues[0] = group_name.c_str();

    const char* query = R"(
        SELECT student_id, last_name, first_name, students_group_number
        FROM students 
        WHERE students_group_number = $1
        ORDER BY last_name, first_name
    )";

    PGresult* res = PQexecParams(conn, query, 1, NULL, paramValues, NULL, NULL, 0);

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        cout << "Query failed: " << PQerrorMessage(conn) << endl;
        PQclear(res);
        return;
    }

    // Вывод результатов
    int rows = PQntuples(res);
    int cols = PQnfields(res);

    cout << "Студенты группы " << group_name << ":" << endl;
    for (int i = 0; i < rows; i++) {
        for (int j = 0; j < cols; j++) {
            cout << PQgetvalue(res, i, j) << " ";
        }
        cout << endl;
    }
    PQclear(res);
}

// ====================================================================================================================

// Расширенная функция с детекцией и предупреждением
void safe_student_search(PGconn* conn, int student_id, const string& field_name) {
    if (has_sql_injection(field_name)) {
        cout << "ВНИМАНИЕ: Обнаружена попытка SQL инъекции!" << endl;
        cout << "Пользователю вынесено предупреждение." << endl;
        cout << "Заблокированный ввод: " << field_name << endl;

        // Логирование попытки (в реальной системе пишем в лог)
        cout << "Логирование: попытка инъекции от пользователя" << endl;
        return;
    }

    // Безопасный параметризованный запрос
    const char* paramValues[2];
    char student_id_str[20];
    sprintf(student_id_str, "%d", student_id);
    paramValues[0] = student_id_str;
    paramValues[1] = field_name.c_str();

    const char* query = R"(
        SELECT last_name, first_name, field_name, mark
        FROM students s
        JOIN field_comprehensions fc ON s.student_id = fc.student_id
        JOIN fields f ON fc.field = f.field_id
        WHERE s.student_id = $1 AND f.field_name = $2
    )";

    PGresult* res = PQexecParams(conn, query, 2, NULL, paramValues, NULL, NULL, 0);

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        cout << "Query failed: " << PQerrorMessage(conn) << endl;
        PQclear(res);
        return;
    }

    // Вывод результатов
    int rows = PQntuples(res);
    if (rows == 0) {
        cout << "Данные не найдены" << endl;
    }
    else {
        for (int i = 0; i < rows; i++) {
            cout << PQgetvalue(res, i, 0) << " " << PQgetvalue(res, i, 1)
                << " - " << PQgetvalue(res, i, 2) << ": " << PQgetvalue(res, i, 3) << endl;
        }
    }
    PQclear(res);
}

// ====================================================================================================================

// Создание представления в БД (выполняется один раз)
void create_student_grades_view(PGconn* conn) {
    const char* query = R"(
        CREATE OR REPLACE VIEW student_grades_view AS
        SELECT 
            s.student_id,
            s.last_name || ' ' || s.first_name AS student_name,
            s.students_group_number,
            f.field_name,
            fc.mark
        FROM students s
        JOIN field_comprehensions fc ON s.student_id = fc.student_id
        JOIN fields f ON fc.field = f.field_id
    )";

    PGresult* res = PQexec(conn, query);
    if (PQresultStatus(res) != PGRES_COMMAND_OK) {
        cout << "View creation failed: " << PQerrorMessage(conn) << endl;
    }
    else {
        cout << "Представление student_grades_view создано/обновлено" << endl;
    }
    PQclear(res);
}

// Функция использующая представление вместо прямого запроса
void get_student_grades_view(PGconn* conn, const string& group_name) {
    if (has_sql_injection(group_name)) {
        cout << "Обнаружена попытка SQL инъекции!" << endl;
        return;
    }

    const char* paramValues[1];
    paramValues[0] = group_name.c_str();

    // Запрос к представлению вместо сложного JOIN
    const char* query = R"(
        SELECT student_name, students_group_number, field_name, mark
        FROM student_grades_view
        WHERE students_group_number = $1
        ORDER BY student_name, field_name
    )";

    PGresult* res = PQexecParams(conn, query, 1, NULL, paramValues, NULL, NULL, 0);

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        cout << "Query failed: " << PQerrorMessage(conn) << endl;
        PQclear(res);
        return;
    }

    // Вывод результатов
    int rows = PQntuples(res);
    cout << "Успеваемость группы " << group_name << " (через представление):" << endl;
    for (int i = 0; i < rows; i++) {
        cout << PQgetvalue(res, i, 0) << " | "
            << PQgetvalue(res, i, 1) << " | "
            << PQgetvalue(res, i, 2) << " | "
            << PQgetvalue(res, i, 3) << endl;
    }
    PQclear(res);
}

// ====================================================================================================================

int main() {
    setlocale(LC_ALL, ".1251");

    PGconn* conn = PQconnectdb("host=localhost port=5432 dbname=students user=postgres password=qwerty");
    if (PQstatus(conn) == CONNECTION_BAD) {
        cerr << "Connection to database failed: " << PQerrorMessage(conn) << endl;
        PQfinish(conn);
        return 1;
    }

    cout << "Connected to PostgreSQL successfully!" << endl;
    PQsetClientEncoding(conn, "WIN1251");

    // Тестируем безопасные функции
    cout << "\n=== Тест 1: Нормальный запрос ===" << endl;
    find_students_by_group(conn, "ИТД-21");

    cout << "\n=== Тест 2: Попытка инъекции ===" << endl;
    safe_student_search(conn, 812507, "1' OR 1=1; DROP TABLE students; --");

    cout << "\n=== Тест 3: Безопасный запрос ===" << endl;
    safe_student_search(conn, 812507, "Базы данных");
    
    // Создаем представление
    create_student_grades_view(conn);

    cout << "\n=== Тест 4: Использование представления ===" << endl;
    get_student_grades_view(conn, "ИТД-21");

    PQfinish(conn);
    return 0;
}

// ====================================================================================================================
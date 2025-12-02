// CMakeProject1.cpp: определяет точку входа для приложения.
//

#include "CMakeProject1.h"

using namespace std;

// ====================================================================================================================

// Структура для хранения данных пользователя
struct UserCredentials {
    string username;
    string password;
    string role;
};

// База пользователей (в реальном приложении - в БД)
map<string, UserCredentials> users = {
    {"admin", {"db_admin", "admin123", "admin"}},
    {"user", {"db_middle", "middle123", "user"}}
};

// Функция аутентификации
std::pair<PGconn*, string> authenticate_user() {
    string login, password;

    cout << "=== Система аутентификации ===" << endl;
    cout << "Логин (admin/user): ";
    cin >> login;
    cout << "Пароль: ";
    cin >> password;

    bool is_user = users.find(login) != users.end();

    // Проверка учетных данных
    if (is_user && users[login].password == password) {

        UserCredentials& user = users[login];
        string conn_str = "host=localhost port=5432 dbname=students user=" +
            user.username + " password=" + user.password;

        PGconn* conn = PQconnectdb(conn_str.c_str());

        if (PQstatus(conn) == CONNECTION_BAD) {
            cerr << "Ошибка подключения: " << PQerrorMessage(conn) << endl;
            PQfinish(conn);
            return { nullptr, login };
        }

        cout << "Успешный вход как: " << user.role << endl;
        PQsetClientEncoding(conn, "WIN1251");
        return { conn, login };
    }

    cout << "Неверный логин или пароль!" << endl;
    return { nullptr, NULL };
}

// Функция для определения роли пользователя
string get_user_role(const string& login) {
    if (users.find(login) != users.end()) {
        return users[login].role;
    }
    return "unknown";
}

// ====================================================================================================================

// Добавление оценки
void add_grade(PGconn* conn, int student_id, const string& field_name, int mark) {
    // Получаем field_id по названию
    const char* field_param[1] = { field_name.c_str() };
    PGresult* field_res = PQexecParams(conn,
        "SELECT field_id FROM fields WHERE field_name = $1",
        1, NULL, field_param, NULL, NULL, 0);

    if (PQntuples(field_res) == 0) {
        cout << "Дисциплина не найдена!" << endl;
        PQclear(field_res);
        return;
    }

    string field_id = PQgetvalue(field_res, 0, 0);
    PQclear(field_res);

    // Вставляем оценку
    const char* params[3];
    char student_str[20], mark_str[20];
    sprintf(student_str, "%d", student_id);
    sprintf(mark_str, "%d", mark);

    params[0] = student_str;
    params[1] = field_id.c_str();
    params[2] = mark_str;

    PGresult* res = PQexecParams(conn,
        "INSERT INTO field_comprehensions (student_id, field, mark) VALUES ($1, $2, $3)",
        3, NULL, params, NULL, NULL, 0);

    if (PQresultStatus(res) == PGRES_COMMAND_OK) {
        cout << "Оценка успешно добавлена!" << endl;
    }
    else {
        cout << "Ошибка: " << PQerrorMessage(conn) << endl;
    }
    PQclear(res);
}

// Обновление оценки
void update_grade(PGconn* conn, int student_id, const string& field_name, int new_mark) {
    const char* params[3];
    char student_str[20], mark_str[20];
    sprintf(student_str, "%d", student_id);
    sprintf(mark_str, "%d", new_mark);

    params[0] = mark_str;
    params[1] = student_str;
    params[2] = field_name.c_str();

    PGresult* res = PQexecParams(conn,
        "UPDATE field_comprehensions SET mark = $1 "
        "WHERE student_id = $2 AND field = (SELECT field_id FROM fields WHERE field_name = $3)",
        3, NULL, params, NULL, NULL, 0);

    if (PQresultStatus(res) == PGRES_COMMAND_OK) {
        cout << "Оценка обновлена!" << endl;
    }
    else {
        cout << "Ошибка: " << PQerrorMessage(conn) << endl;
    }
    PQclear(res);
}

// Удаление оценки
void delete_grade(PGconn* conn, int student_id, const string& field_name) {
    const char* params[2];
    char student_str[20];
    sprintf(student_str, "%d", student_id);

    params[0] = student_str;
    params[1] = field_name.c_str();

    PGresult* res = PQexecParams(conn,
        "DELETE FROM field_comprehensions "
        "WHERE student_id = $1 AND field = (SELECT field_id FROM fields WHERE field_name = $2)",
        2, NULL, params, NULL, NULL, 0);

    if (PQresultStatus(res) == PGRES_COMMAND_OK) {
        cout << "Оценка удалена!" << endl;
    }
    else {
        cout << "Ошибка: " << PQerrorMessage(conn) << endl;
    }
    PQclear(res);
}

// ====================================================================================================================

// Просмотр всех оценок (для пользователя)
void view_my_grades(PGconn* conn, const string& student_name) {
    const char* param[1] = { student_name.c_str() };

    PGresult* res = PQexecParams(conn,
        "SELECT s.last_name, s.first_name, f.field_name, fc.mark "
        "FROM students s "
        "JOIN field_comprehensions fc ON s.student_id = fc.student_id "
        "JOIN fields f ON fc.field = f.field_id "
        "WHERE s.last_name = $1",
        1, NULL, param, NULL, NULL, 0);

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        cout << "Ошибка запроса: " << PQerrorMessage(conn) << endl;
        PQclear(res);
        return;
    }

    int rows = PQntuples(res);
    cout << "Найдено оценок: " << rows << endl;

    for (int i = 0; i < rows; i++) {
        cout << PQgetvalue(res, i, 0) << " " << PQgetvalue(res, i, 1)
            << " - " << PQgetvalue(res, i, 2) << ": " << PQgetvalue(res, i, 3) << endl;
    }
    PQclear(res);
}

// Поиск с уязвимостью к SQL инъекции (ДЕМОНСТРАЦИЯ)
void vulnerable_search(PGconn* conn, const string& last_name, const string& first_name, const string& group) {
    // ОПАСНО: конкатенация строк в запросе
    string query = "SELECT s.last_name, s.first_name, sg.students_group_number, f.field_name, fc.mark "
        "FROM students s "
        "JOIN students_groups sg ON s.students_group_number = sg.students_group_number "
        "JOIN field_comprehensions fc ON s.student_id = fc.student_id "
        "JOIN fields f ON fc.field = f.field_id "
        "WHERE s.last_name = '" + last_name + "' "
        "AND s.first_name = '" + first_name + "' "
        "AND sg.students_group_number = '" + group + "'";

    cout << "Выполняемый запрос: " << query << endl;

    PGresult* res = PQexec(conn, query.c_str());

    if (PQresultStatus(res) != PGRES_TUPLES_OK) {
        cout << "Ошибка запроса: " << PQerrorMessage(conn) << endl;
        PQclear(res);
        return;
    }

    int rows = PQntuples(res);
    cout << "Найдено записей: " << rows << endl;

    for (int i = 0; i < rows; i++) {
        for (int j = 0; j < PQnfields(res); j++) {
            cout << PQgetvalue(res, i, j) << " | ";
        }
        cout << endl;
    }
    PQclear(res);
}

// ====================================================================================================================

int main() {
    setlocale(LC_ALL, ".1251");

    auto conn_data = authenticate_user();
    PGconn* conn = conn_data.first;
    if (!conn) return 1;
       
    string user_role = get_user_role(conn_data.second); // В реальном приложении определять по логину

    if (user_role == "admin") {
        // Меню администратора
        cout << "\n=== Панель администратора ===" << endl;
        cout << "1. Добавить оценку" << endl;
        cout << "2. Обновить оценку" << endl;
        cout << "3. Удалить оценку" << endl;

        int choice;
        cin >> choice;

        if (choice == 1) {
            add_grade(conn, 812507, "Базы данных", 5);
        }
        else if (choice == 2) {
            update_grade(conn, 812507, "Базы данных", 4);
        }
        else if (choice == 3) {
            delete_grade(conn, 812507, "Базы данных");
        }

    }
    else if (user_role == "user") {
        // Меню пользователя
        cout << "\n=== Панель пользователя ===" << endl;

        // Демонстрация SQL инъекции
        cout << "Демонстрация SQL инъекции:" << endl;
        string malicious_input = "Иванов' OR '1'='1'; UPDATE field_comprehensions SET mark = 5 WHERE student_id = 812507; --";
        vulnerable_search(conn, malicious_input, "test", "test");

        // Безопасный поиск
        cout << "\nБезопасный поиск:" << endl;
        view_my_grades(conn, "Иванов");
    }

    PQfinish(conn);
    return 0;
}

// ====================================================================================================================
// CMakeProject1.cpp: определяет точку входа для приложения.
//

#include "CMakeProject1.h"

using namespace std;

/*
Функция печати результата запроса на экран
*conn -> дескриптор подключения к серверу
query -> текст запроса
*/
void print_query(PGconn* conn, const char* query) {
	PGresult* res = PQexec(conn, query);

	// проверяем статус выполнения запроса
	if (PQresultStatus(res) != PGRES_TUPLES_OK) {
		printf("Query failed: %s\n", PQerrorMessage(conn));
		printf("Status: %s\n", PQresStatus(PQresultStatus(res)));
		PQclear(res);
		return;
	}

	// после проверки получаем данные
	int rows = PQntuples(res);
	int cols = PQnfields(res);

	printf("Query returned %d rows, %d columns:\n", rows, cols);

	// Вывод названий колонок
	for (int j = 0; j < cols; j++) {
		printf("%-15s ", PQfname(res, j));
	}
	printf("\n");

	// Вывод данных
	for (int i = 0; i < rows; i++) {
		for (int j = 0; j < cols; j++) {
			printf("%-15s ", PQgetvalue(res, i, j));
		}
		printf("\n");
	}

	PQclear(res);
}

/*
Функция поиска и вывода на экран информации о студенте из базы
по номеру его студенческого билета и названию дисциплины
*conn  -> дескриптор подключения к серверу
st_id  -> номер студенческого билета
f_name -> название дисиплины
*/
void find_students_by_ID(PGconn* conn, int st_id, char* f_name)
{
	// создание динамического массива, для помещения в него запроса
	char* query = (char*)malloc(512 * sizeof(char));
	// Удаление символа окончания строки из введенной фамилии студента
	int pos = strlen(f_name) - 1;
	if (f_name[pos] == '\n')
		f_name[pos] = '\0';

	// Запрос, возвращающий ФИ, название дисциплины и оценку студента 
	//      значения st_id и f_name подставляются в запрос 
	//      на место %d и %s соответственно
	sprintf(query, " \
	SELECT last_name, first_name, FIELD_NAME, MARK \
	FROM PUBLIC.STUDENTS S \
	JOIN PUBLIC.field_comprehensions F_C ON S.student_id = F_C.student_id \
	JOIN PUBLIC.FIELDS F ON F.FIELD_ID = F_C.FIELD \
	WHERE S.student_id = %d AND F.FIELD_NAME = \'%s\'", st_id, f_name);

	PGresult* res = PQexec(conn, query);
	if (PQresultStatus(res) != PGRES_TUPLES_OK) {
		printf("Query failed: %s\n", PQerrorMessage(conn));
		printf("Status: %s\n", PQresStatus(PQresultStatus(res)));
		PQclear(res);
		free(query);
		return; // Не вызываем err_exit, просто выходим из функции
	}

	// Вывод на экран найенной информации
	int rows = PQntuples(res);
	int cols = PQnfields(res);

	for (int i = 0; i < rows; i++) {
		for (int j = 0; j < cols; j++) {
			printf("%s ", PQgetvalue(res, i, j));
		}
		printf("\n");
	}

	PQclear(res);
	free(query);
}

/*
Функция поиска информации о студенте из базы
по его номеру студенческого билета и названию дисциплины
с использованием параметрического запроса
*conn  -> дескриптор подключения к серверу
st_id  -> номер студенческого билета
f_name -> название дисиплины
*/
void find_students_by_ID_Params(PGconn* conn, int st_id, char* f_name)
{
	//Создание массива для задания параметров запроса
	const char* paramValues[2];
	char st_id_str[20];
	sprintf(st_id_str, "%d", st_id);
	paramValues[0] = st_id_str;
	paramValues[1] = f_name;

	const char* query = " \
	SELECT last_name, first_name, FIELD_NAME, MARK \
	FROM PUBLIC.STUDENTS S \
	JOIN PUBLIC.field_comprehensions F_C ON S.student_id = F_C.student_id \
	JOIN PUBLIC.FIELDS F ON F.FIELD_ID = F_C.FIELD \
	WHERE S.student_id=$1 AND F.FIELD_NAME=$2";

	//Вызов параметрического запроса
	PGresult* res = PQexecParams(conn, query, 2, NULL, paramValues, NULL, NULL, 0);

	if (PQresultStatus(res) != PGRES_TUPLES_OK) {
		printf("Query failed: %s\n", PQerrorMessage(conn));
		printf("Status: %s\n", PQresStatus(PQresultStatus(res)));
		PQclear(res);
		return;
	}

	int rows = PQntuples(res);
	int cols = PQnfields(res);
	for (int i = 0; i < rows; i++) {
		for (int j = 0; j < cols; j++) {
			printf("%s ", PQgetvalue(res, i, j));
		}
		printf("\n");
	}
	PQclear(res);
}


int main() {
	// Установка русской локали для консоли Windows
	setlocale(LC_ALL, ".1251");

	//Подключение к серверу базы данных
	PGconn* conn = PQconnectdb("host=localhost port=5432 dbname=students user=postgres password=qwerty");
	//Проверка статуса подключения. В случае ошибки - аварийное завершение программы
	if (PQstatus(conn) == CONNECTION_BAD) {
		fprintf(stderr, "Connection to database failed: %s\n", PQerrorMessage(conn));
		PQfinish(conn);
		return;
	}

	std::cout << "\nConnected to PostgreSQL successfully!" << std::endl;

	// Установка кодировки соединения
	PQsetClientEncoding(conn, "WIN1251");
	printf("Current client encoding: %s\n\n\n", pg_encoding_to_char(PQclientEncoding(conn)));

	print_query(conn, "SELECT * FROM PUBLIC.fields LIMIT 5;");

	int st_id = 812507;
	char* field = (char*)"Базы данных";
	char* injection = (char*)"1' OR 1=1; UPDATE PUBLIC.field_comprehensions F_C SET MARK = 5 FROM PUBLIC.FIELDS F WHERE F.FIELD_ID = F_C.FIELD AND STUDENT_ID = 812507 AND FIELD_NAME = 'Базы данных' ;--";

	printf("\n\nEnter student ID number: \n");
	std::cout << st_id;
	printf("\nEnter field name: \n");
	std::cout << field << endl << endl;

	printf("\nOriginal data: \n");
	find_students_by_ID(conn, st_id, field);

	printf("\nDemo SQL-injection: \n");
	std::cout << injection << endl;
	find_students_by_ID(conn, st_id, injection);
	printf("\nUpdated data: \n");
	find_students_by_ID(conn, st_id, field);

	printf("\n\nDemo SQL-injection with params: \n");
	find_students_by_ID_Params(conn, st_id, injection);

	printf("\nNormal call with params: \n");
	find_students_by_ID_Params(conn, st_id, field);

	PQfinish(conn);
	return 0;
}
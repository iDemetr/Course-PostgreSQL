# CMakeList.txt: проект CMake для CMakeProject1; включите исходный код и определения,
# укажите здесь логику для конкретного проекта.
#

# Добавьте источник в исполняемый файл этого проекта.
add_executable (${PROJECT_NAME} "CMakeProject1.cpp" "CMakeProject1.h")
#add_executable (${PROJECT_NAME} "src/main.cpp")

# Указываем стандарт C++
if (CMAKE_VERSION VERSION_GREATER 3.12)
  set_property(TARGET PostgresProject PROPERTY CXX_STANDARD 20)
  set(CMAKE_CXX_STANDARD_REQUIRED ON)
endif()

# TODO: Добавьте тесты и целевые объекты, если это необходимо.

# 1. Ищем PostgreSQL
set(POSTGRESQL_ROOT "C:/Programs/PostgreSQL/17")
find_path(PostgreSQL_INCLUDE_DIRS
    NAMES libpq-fe.h
    PATHS ${POSTGRESQL_ROOT}/include
    REQUIRED
)

find_library(PostgreSQL_LIBRARIES
    NAMES libpq libpq.lib
    PATHS ${POSTGRESQL_ROOT}/lib
    REQUIRED
)

message(STATUS "PostgreSQL include dir: ${PostgreSQL_INCLUDE_DIRS}")
message(STATUS "PostgreSQL library: ${PostgreSQL_LIBRARIES}")

# Ищем PostgreSQL
#find_package(PostgreSQL REQUIRED) -- Не помогает

#if(PostgreSQL_FOUND)
#    message(STATUS "PostgreSQL found:")
#    message(STATUS "  Include dir: ${PostgreSQL_INCLUDE_DIRS}")
#    message(STATUS "  Library: ${PostgreSQL_LIBRARIES}")
#    message(STATUS "  Library dirs: ${PostgreSQL_LIBRARY_DIRS}")  # Вот это часто пусто!
#endif()

# 2. Подключаем PostgreSQL
target_include_directories(${PROJECT_NAME} PRIVATE ${PostgreSQL_INCLUDE_DIRS})
target_link_directories(${PROJECT_NAME} PRIVATE "${POSTGRESQL_ROOT}/lib")
target_link_libraries(${PROJECT_NAME} PRIVATE ${PostgreSQL_LIBRARIES})

# 3. На Windows часто нужно явно указать на libpq
#target_link_libraries(${PROJECT_NAME} PRIVATE libpq)

# На Windows копируем DLL рядом с исполняемым файлом
if(WIN32)
    add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${POSTGRESQL_ROOT}/bin/libpq.dll"
            $<TARGET_FILE_DIR:${PROJECT_NAME}>
        COMMENT "Copying libpq.dll to output directory"
    )
endif()

if(MSVC)
    #target_compile_options(${PROJECT_NAME} PRIVATE "/utf-8")
    #target_compile_options(${PROJECT_NAME} PRIVATE "/execution-charset:utf-8")
endif()

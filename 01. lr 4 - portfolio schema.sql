DROP TABLE IF EXISTS student_portfolios CASCADE;
DROP TABLE IF EXISTS portfolio_projects CASCADE;
DROP TABLE IF EXISTS portfolio_skills CASCADE;

-- 1. Создаем схему
CREATE SCHEMA IF NOT EXISTS portfolio_schema;

-- student_portfolios - Основное портфолио
CREATE TABLE portfolio_schema.student_portfolios (
    portfolio_id SERIAL PRIMARY KEY,
    student_id INTEGER NOT NULL REFERENCES students(student_id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,  		-- Название портфолио
    description TEXT,             		-- Описание
    is_public BOOLEAN DEFAULT false,  	-- Публичное/приватное
    created_date DATE DEFAULT CURRENT_DATE,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(student_id, title)  			-- У студента не может быть двух портфолио с одинаковым названием
);

-- portfolio_projects - Проекты в портфолио
CREATE TABLE portfolio_schema.portfolio_projects (
    project_id SERIAL PRIMARY KEY,
    portfolio_id INTEGER NOT NULL REFERENCES portfolio_schema.student_portfolios(portfolio_id) ON DELETE CASCADE,
    project_name VARCHAR(150) NOT NULL,
    project_description TEXT,
    project_url VARCHAR(500),     		-- Ссылка на проект (GitHub, сайт и т.д.)
    start_date DATE,
    end_date DATE,
    technologies TEXT[],          		-- Массив технологий
    project_type VARCHAR(50) CHECK (project_type IN (
        'учебный', 'личный', 'коммерческий', 'хакатон', 'исследование'
    )),
    is_team_project BOOLEAN DEFAULT false
);

-- portfolio_skills - Навыки и компетенции
CREATE TABLE portfolio_schema.portfolio_skills (
    skill_id SERIAL PRIMARY KEY,
    portfolio_id INTEGER NOT NULL REFERENCES portfolio_schema.student_portfolios(portfolio_id) ON DELETE CASCADE,
    skill_name VARCHAR(100) NOT NULL,
    skill_category VARCHAR(50) CHECK (skill_category IN (
        'programming', 'design', 'management', 'analytics', 'soft_skills'
    )),
    proficiency_level INTEGER CHECK (proficiency_level BETWEEN 1 AND 5),  -- Уровень владения 1-5
    years_experience NUMERIC(3,1),  	-- Опыт в годах
    certified BOOLEAN DEFAULT false  	-- Наличие сертификата
);


INSERT INTO portfolio_schema.student_portfolios (student_id, title, description, is_public)
VALUES (812513, 'Frontend Developer Portfolio', 'Портфолио веб-разработчика', true);

SELECT * FROM portfolio_schema.student_portfolios;
 
INSERT INTO portfolio_schema.portfolio_projects 
(portfolio_id, project_name, project_description, technologies, project_type)
VALUES 
(1, 'Интернет-магазин на React', 'Полнофункциональный магазин с корзиной', 
 '{"JavaScript", "React", "Node.js"}', 'учебный');

SELECT * FROM portfolio_schema.portfolio_projects;
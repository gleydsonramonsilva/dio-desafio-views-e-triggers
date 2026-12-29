-- ============================================================================
-- DESAFIO DIO: PERSONALIZANDO ACESSOS COM VIEWS E GATILHOS (TRIGGERS) NO MYSQL
-- SGBD: MySQL 8.0 CE
-- ============================================================================

-- ============================================================================
-- PARTE 1: PERSONALIZANDO ACESSOS COM VIEWS E PERMISSÕES (CENÁRIO COMPANY)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS company
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE company;

-- Estrutura base (idempotente caso já exista no ambiente)
CREATE TABLE IF NOT EXISTS department (
  Dname VARCHAR(30) NOT NULL,
  Dnumber INT NOT NULL PRIMARY KEY,
  Mgr_ssn CHAR(9) NOT NULL,
  Mgr_start_date DATE,
  UNIQUE KEY uk_department_dname (Dname)
);

CREATE TABLE IF NOT EXISTS dept_locations (
  Dnumber INT NOT NULL,
  Dlocation VARCHAR(30) NOT NULL,
  PRIMARY KEY (Dnumber, Dlocation),
  CONSTRAINT fk_dept_locations_dept
    FOREIGN KEY (Dnumber) REFERENCES department(Dnumber)
);

CREATE TABLE IF NOT EXISTS employee (
  Fname VARCHAR(15) NOT NULL,
  Minit CHAR(1),
  Lname VARCHAR(15) NOT NULL,
  Ssn CHAR(9) NOT NULL PRIMARY KEY,
  Bdate DATE,
  Address VARCHAR(50),
  Sex CHAR(1),
  Salary DECIMAL(10, 2),
  Super_ssn CHAR(9),
  Dno INT NOT NULL,
  CONSTRAINT fk_employee_dept
    FOREIGN KEY (Dno) REFERENCES department(Dnumber)
);

CREATE TABLE IF NOT EXISTS project (
  Pname VARCHAR(30) NOT NULL,
  Pnumber INT NOT NULL PRIMARY KEY,
  Plocation VARCHAR(30),
  Dnum INT NOT NULL,
  CONSTRAINT fk_project_dept
    FOREIGN KEY (Dnum) REFERENCES department(Dnumber)
);

CREATE TABLE IF NOT EXISTS works_on (
  Essn CHAR(9) NOT NULL,
  Pno INT NOT NULL,
  Hours DECIMAL(4, 1) NOT NULL,
  PRIMARY KEY (Essn, Pno),
  CONSTRAINT fk_works_on_emp
    FOREIGN KEY (Essn) REFERENCES employee(Ssn),
  CONSTRAINT fk_works_on_proj
    FOREIGN KEY (Pno) REFERENCES project(Pnumber)
);

CREATE TABLE IF NOT EXISTS dependent (
  Essn CHAR(9) NOT NULL,
  Dependent_name VARCHAR(30) NOT NULL,
  Sex CHAR(1),
  Bdate DATE,
  Relationship VARCHAR(20),
  PRIMARY KEY (Essn, Dependent_name),
  CONSTRAINT fk_dependent_emp
    FOREIGN KEY (Essn) REFERENCES employee(Ssn)
);

-- Carga inicial de dados para validação das views
INSERT IGNORE INTO department (Dname, Dnumber, Mgr_ssn, Mgr_start_date) VALUES
('Research', 5, '333445555', '1988-05-22'),
('Administration', 4, '987654321', '1995-01-01'),
('Headquarters', 1, '888665555', '1981-06-19');

INSERT IGNORE INTO dept_locations (Dnumber, Dlocation) VALUES
(1, 'Houston'),
(4, 'Stafford'),
(5, 'Bellaire'),
(5, 'Sugarland'),
(5, 'Houston');

INSERT IGNORE INTO employee (Fname, Minit, Lname, Ssn, Bdate, Address, Sex, Salary, Super_ssn, Dno) VALUES
('John', 'B', 'Smith', '123456789', '1965-01-09', '731 Fondren, Houston, TX', 'M', 30000.00, '333445555', 5),
('Franklin', 'T', 'Wong', '333445555', '1955-12-08', '638 Voss, Houston, TX', 'M', 40000.00, '888665555', 5),
('Alicia', 'J', 'Zelaya', '999887777', '1968-01-19', '3321 Castle, Spring, TX', 'F', 25000.00, '987654321', 4),
('Jennifer', 'S', 'Wallace', '987654321', '1941-06-20', '291 Berry, Bellaire, TX', 'F', 43000.00, '888665555', 4),
('Ramesh', 'K', 'Narayan', '666884444', '1962-09-15', '975 Fire Oak, Humble, TX', 'M', 38000.00, '333445555', 5),
('Joyce', 'A', 'English', '453453453', '1972-07-31', '5631 Rice, Houston, TX', 'F', 25000.00, '333445555', 5),
('Ahmad', 'V', 'Jabbar', '987987987', '1969-03-29', '980 Dallas, Houston, TX', 'M', 25000.00, '987654321', 4),
('James', 'E', 'Borg', '888665555', '1937-11-10', '450 Stone, Houston, TX', 'M', 55000.00, NULL, 1);

INSERT IGNORE INTO project (Pname, Pnumber, Plocation, Dnum) VALUES
('ProductX', 1, 'Bellaire', 5),
('ProductY', 2, 'Sugarland', 5),
('ProductZ', 3, 'Houston', 5),
('Computerization', 10, 'Stafford', 4),
('Reorganization', 20, 'Houston', 1),
('Newbenefits', 30, 'Stafford', 4);

INSERT IGNORE INTO works_on (Essn, Pno, Hours) VALUES
('123456789', 1, 32.5),
('123456789', 2, 7.5),
('666884444', 3, 40.0),
('453453453', 1, 20.0),
('453453453', 2, 20.0),
('333445555', 2, 10.0),
('333445555', 3, 10.0),
('333445555', 10, 10.0),
('333445555', 20, 10.0),
('999887777', 30, 30.0),
('999887777', 10, 10.0),
('987987987', 10, 35.0),
('987987987', 30, 5.0),
('987654321', 30, 20.0),
('987654321', 20, 15.0),
('888665555', 20, 16.0);

INSERT IGNORE INTO dependent (Essn, Dependent_name, Sex, Bdate, Relationship) VALUES
('333445555', 'Alice', 'F', '1986-04-05', 'Daughter'),
('333445555', 'Theodore', 'M', '1983-10-25', 'Son'),
('333445555', 'Joy', 'F', '1958-05-03', 'Spouse'),
('987654321', 'Abner', 'M', '1942-02-28', 'Spouse'),
('123456789', 'Michael', 'M', '1988-01-04', 'Son'),
('123456789', 'Alice', 'F', '1988-12-30', 'Daughter'),
('123456789', 'Elizabeth', 'F', '1967-05-05', 'Spouse');

-- ----------------------------------------------------------------------------
-- 1.1 Criação das Views
-- ----------------------------------------------------------------------------

-- View 1: Número de empregados por departamento e localidade
CREATE OR REPLACE VIEW vw_empregados_dept_localidade AS
SELECT
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento,
  dl.Dlocation AS localidade,
  COUNT(DISTINCT e.Ssn) AS total_empregados
FROM department d
INNER JOIN dept_locations dl ON dl.Dnumber = d.Dnumber
LEFT JOIN employee e ON e.Dno = d.Dnumber
GROUP BY d.Dnumber, d.Dname, dl.Dlocation
ORDER BY d.Dname ASC, dl.Dlocation ASC;

-- View 2: Lista de departamentos e seus gerentes
CREATE OR REPLACE VIEW vw_departamentos_gerentes AS
SELECT
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento,
  m.Ssn AS ssn_gerente,
  CONCAT(m.Fname, ' ', COALESCE(CONCAT(m.Minit, '. '), ''), m.Lname) AS nome_gerente,
  d.Mgr_start_date AS inicio_gestao
FROM department d
INNER JOIN employee m ON m.Ssn = d.Mgr_ssn
ORDER BY d.Dname ASC;

-- View 3: Projetos com maior número de empregados (ordenação decrescente)
CREATE OR REPLACE VIEW vw_projetos_maior_num_empregados AS
SELECT
  p.Pnumber AS codigo_projeto,
  p.Pname AS projeto,
  p.Plocation AS local_projeto,
  COUNT(w.Essn) AS total_empregados,
  COALESCE(SUM(w.Hours), 0) AS total_horas_alocadas
FROM project p
LEFT JOIN works_on w ON w.Pno = p.Pnumber
GROUP BY p.Pnumber, p.Pname, p.Plocation
ORDER BY total_empregados DESC, p.Pname ASC;

-- View 4: Lista de projetos, departamentos e gerentes
CREATE OR REPLACE VIEW vw_projetos_departamentos_gerentes AS
SELECT
  p.Pnumber AS codigo_projeto,
  p.Pname AS projeto,
  p.Plocation AS local_projeto,
  d.Dnumber AS codigo_departamento,
  d.Dname AS departamento,
  CONCAT(m.Fname, ' ', COALESCE(CONCAT(m.Minit, '. '), ''), m.Lname) AS nome_gerente
FROM project p
INNER JOIN department d ON d.Dnumber = p.Dnum
INNER JOIN employee m ON m.Ssn = d.Mgr_ssn
ORDER BY p.Pnumber ASC;

-- View 5: Empregados que possuem dependentes e indicação se são gerentes
CREATE OR REPLACE VIEW vw_empregados_dependentes_gerente AS
SELECT
  e.Ssn AS ssn_empregado,
  CONCAT(e.Fname, ' ', COALESCE(CONCAT(e.Minit, '. '), ''), e.Lname) AS nome_empregado,
  COUNT(dep.Dependent_name) AS total_dependentes,
  CASE
    WHEN d.Mgr_ssn IS NOT NULL THEN 'Sim'
    ELSE 'Não'
  END AS eh_gerente,
  COALESCE(d.Dname, 'N/A') AS departamento_gerenciado
FROM employee e
INNER JOIN dependent dep ON dep.Essn = e.Ssn
LEFT JOIN department d ON d.Mgr_ssn = e.Ssn
GROUP BY e.Ssn, e.Fname, e.Minit, e.Lname, d.Mgr_ssn, d.Dname
ORDER BY total_dependentes DESC, nome_empregado ASC;

-- View 6 (Complementar para perfil employee): Dados públicos de empregados sem expor departamento ou gerência
CREATE OR REPLACE VIEW vw_employee_publico AS
SELECT
  Ssn AS ssn_empregado,
  CONCAT(Fname, ' ', COALESCE(CONCAT(Minit, '. '), ''), Lname) AS nome_empregado,
  Sex AS genero,
  Address AS endereco
FROM employee;

-- Consultas de validação das Views
SELECT * FROM vw_empregados_dept_localidade;
SELECT * FROM vw_departamentos_gerentes;
SELECT * FROM vw_projetos_maior_num_empregados;
SELECT * FROM vw_projetos_departamentos_gerentes;
SELECT * FROM vw_empregados_dependentes_gerente;

-- ----------------------------------------------------------------------------
-- 1.2 Criação de Usuários e Definição de Permissões (DCL)
-- ----------------------------------------------------------------------------
-- Regra de negócio:
-- - 'gerente'@'localhost': acesso às informações de employee, departamento e todas as views gerenciais.
-- - 'employee'@'localhost': sem acesso às informações de departamentos ou gerentes; acessa apenas visão pública básica e projetos sem dados de gerência/departamento.

DROP USER IF EXISTS 'gerente'@'localhost';
DROP USER IF EXISTS 'employee'@'localhost';

CREATE USER 'gerente'@'localhost' IDENTIFIED BY 'Gerente@2026!';
CREATE USER 'employee'@'localhost' IDENTIFIED BY 'Employee@2026!';

-- Permissões para o perfil GERENTE (employee + department + views completas)
GRANT SELECT ON company.employee TO 'gerente'@'localhost';
GRANT SELECT ON company.department TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_empregados_dept_localidade TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_departamentos_gerentes TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_projetos_maior_num_empregados TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_projetos_departamentos_gerentes TO 'gerente'@'localhost';
GRANT SELECT ON company.vw_empregados_dependentes_gerente TO 'gerente'@'localhost';

-- Permissões restritas para o perfil EMPLOYEE (sem acesso a department, gerentes ou salários)
GRANT SELECT ON company.vw_employee_publico TO 'employee'@'localhost';
GRANT SELECT ON company.vw_projetos_maior_num_empregados TO 'employee'@'localhost';

FLUSH PRIVILEGES;

-- Conferência dos privilégios aplicados
SHOW GRANTS FOR 'gerente'@'localhost';
SHOW GRANTS FOR 'employee'@'localhost';


-- ============================================================================
-- PARTE 2: CRIANDO GATILHOS (TRIGGERS) PARA CENÁRIO DE E-COMMERCE
-- ============================================================================

CREATE DATABASE IF NOT EXISTS ecommerce
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE ecommerce;

-- Tabela principal de usuários/clientes do e-commerce
CREATE TABLE IF NOT EXISTS usuarios (
  id_usuario INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(120) NOT NULL UNIQUE,
  cpf CHAR(11) NOT NULL UNIQUE,
  data_cadastro DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabela de histórico/auditoria para contas excluídas (BEFORE DELETE)
CREATE TABLE IF NOT EXISTS usuarios_excluidos_log (
  id_log INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario_original INT UNSIGNED NOT NULL,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(120) NOT NULL,
  cpf CHAR(11) NOT NULL,
  data_cadastro_original DATETIME NOT NULL,
  data_exclusao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  usuario_db_executor VARCHAR(100) NOT NULL
);

-- Tabela de colaboradores do e-commerce
CREATE TABLE IF NOT EXISTS colaboradores (
  id_colaborador INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  cargo VARCHAR(60) NOT NULL,
  salario_base DECIMAL(10, 2) NOT NULL,
  data_admissao DATE NOT NULL,
  ultima_atualizacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Tabela de histórico de alterações salariais (BEFORE UPDATE)
CREATE TABLE IF NOT EXISTS historico_salarios_colaboradores (
  id_historico INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_colaborador INT UNSIGNED NOT NULL,
  nome_colaborador VARCHAR(100) NOT NULL,
  cargo VARCHAR(60) NOT NULL,
  salario_anterior DECIMAL(10, 2) NOT NULL,
  salario_novo DECIMAL(10, 2) NOT NULL,
  diferenca DECIMAL(10, 2) NOT NULL,
  data_alteracao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  usuario_db_executor VARCHAR(100) NOT NULL
);

-- Carga inicial de dados para teste dos gatilhos
INSERT IGNORE INTO usuarios (id_usuario, nome, email, cpf) VALUES
(1, 'Lucas Almeida', 'lucas.almeida@email.com', '11122233344'),
(2, 'Mariana Costa', 'mariana.costa@email.com', '55566677788');

INSERT IGNORE INTO colaboradores (id_colaborador, nome, cargo, salario_base, data_admissao) VALUES
(1, 'Rafael Souza', 'Analista de E-commerce', 4200.00, '2024-03-10'),
(2, 'Camila Ribeiro', 'Coordenadora de Logística', 6500.00, '2023-08-15');

-- ----------------------------------------------------------------------------
-- 2.1 Trigger de Remoção (BEFORE DELETE): Backup de usuários antes de excluir conta
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_before_delete_usuario;

DELIMITER $$
CREATE TRIGGER trg_before_delete_usuario
BEFORE DELETE ON usuarios
FOR EACH ROW
BEGIN
  INSERT INTO usuarios_excluidos_log (
    id_usuario_original,
    nome,
    email,
    cpf,
    data_cadastro_original,
    data_exclusao,
    usuario_db_executor
  ) VALUES (
    OLD.id_usuario,
    OLD.nome,
    OLD.email,
    OLD.cpf,
    OLD.data_cadastro,
    NOW(),
    CURRENT_USER()
  );
END $$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 2.2 Trigger de Atualização (BEFORE UPDATE): Validação e auditoria de salário base
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_before_update_salario_colaborador;

DELIMITER $$
CREATE TRIGGER trg_before_update_salario_colaborador
BEFORE UPDATE ON colaboradores
FOR EACH ROW
BEGIN
  -- Impede redução salarial indevida ou salário base inválido
  IF NEW.salario_base <= 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Erro: O salário base deve ser maior que zero.';
  END IF;

  -- Registra o histórico sempre que houver alteração no salário base
  IF OLD.salario_base <> NEW.salario_base THEN
    INSERT INTO historico_salarios_colaboradores (
      id_colaborador,
      nome_colaborador,
      cargo,
      salario_anterior,
      salario_novo,
      diferenca,
      data_alteracao,
      usuario_db_executor
    ) VALUES (
      OLD.id_colaborador,
      OLD.nome,
      NEW.cargo,
      OLD.salario_base,
      NEW.salario_base,
      (NEW.salario_base - OLD.salario_base),
      NOW(),
      CURRENT_USER()
    );
  END IF;

  SET NEW.ultima_atualizacao = NOW();
END $$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 2.3 Trigger Complementar de Inserção (BEFORE INSERT): Padronização de novos colaboradores
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_before_insert_colaborador;

DELIMITER $$
CREATE TRIGGER trg_before_insert_colaborador
BEFORE INSERT ON colaboradores
FOR EACH ROW
BEGIN
  IF NEW.salario_base < 1518.00 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Erro: O salário base inicial não pode ser inferior ao piso vigente (R$ 1518.00).';
  END IF;

  SET NEW.nome = TRIM(NEW.nome);
  SET NEW.cargo = TRIM(NEW.cargo);
  SET NEW.ultima_atualizacao = NOW();
END $$
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 2.4 Testes Práticos dos Gatilhos (Triggers)
-- ----------------------------------------------------------------------------

-- Teste 1: Exclusão de usuário (dispara trg_before_delete_usuario)
DELETE FROM usuarios WHERE id_usuario = 1;
SELECT * FROM usuarios_excluidos_log;

-- Teste 2: Inserção de novo colaborador (dispara trg_before_insert_colaborador)
INSERT INTO colaboradores (nome, cargo, salario_base, data_admissao)
VALUES ('Beatriz Mendes', 'Especialista de Atendimento', 3600.00, '2026-01-15');

-- Teste 3: Atualização de salário base (dispara trg_before_update_salario_colaborador)
UPDATE colaboradores
SET salario_base = 4850.00
WHERE id_colaborador = 1;

SELECT * FROM colaboradores;
SELECT * FROM historico_salarios_colaboradores;

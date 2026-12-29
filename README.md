# Personalizando Acessos com Views e Gatilhos (Triggers) no MySQL

Repositório desenvolvido como parte da formação **SQL Database Specialist**, abordando controle de acesso granular via **Views e DCL (`CREATE USER` / `GRANT`)** no cenário `company` e automação de auditoria e regras de negócio via **Triggers (`BEFORE DELETE`, `BEFORE UPDATE`, `BEFORE INSERT`)** no cenário `ecommerce`.

---

## Estrutura do Projeto

* **`desafio_views_triggers.sql`**: Script SQL completo e idempotente para o **MySQL Workbench 8.0 CE**, contendo a criação das estruturas, carga de dados de teste, views, permissões de usuários e gatilhos de auditoria.
* **`README.md`**: Documentação técnica detalhando as decisões de modelagem, regras de acesso e funcionamento dos gatilhos.

---

## Parte 1 – Personalizando Acessos com Views (`company`)

### Views Criadas

| View | Objetivo | Tabelas Envolvidas |
| :--- | :--- | :--- |
| `vw_empregados_dept_localidade` | Exibe o total de empregados agrupados por departamento e localidade. | `department`, `dept_locations`, `employee` |
| `vw_departamentos_gerentes` | Lista todos os departamentos e os dados de seus respectivos gerentes. | `department`, `employee` |
| `vw_projetos_maior_num_empregados` | Ordena os projetos de forma decrescente pela quantidade de empregados alocados e horas totais. | `project`, `works_on` |
| `vw_projetos_departamentos_gerentes` | Consolida cada projeto com o departamento responsável e o gerente da área. | `project`, `department`, `employee` |
| `vw_empregados_dependentes_gerente` | Lista empregados com dependentes e sinaliza (`Sim`/`Não`) se ocupam cargo de gerência. | `employee`, `dependent`, `department` |
| `vw_employee_publico` | Expõe apenas dados cadastrais não sensíveis dos colaboradores (sem salários, departamentos ou gerência). | `employee` |

### Estratégia de Permissões (`DCL`)

Para aplicar o **Princípio do Menor Privilégio**, foram criados dois perfis distintos de acesso no MySQL:

1. **Usuário `gerente` (`'gerente'@'localhost'`)**:
   * Possui permissão `SELECT` nas tabelas `employee` e `department`, além de acesso irrestrito às cinco views analíticas e gerenciais (`vw_empregados_dept_localidade`, `vw_departamentos_gerentes`, `vw_projetos_maior_num_empregados`, `vw_projetos_departamentos_gerentes` e `vw_empregados_dependentes_gerente`).
2. **Usuário `employee` (`'employee'@'localhost'`)**:
   * **Não possui acesso** à tabela `department`, à tabela `employee` completa (que contém salários) nem às views que expõem vínculos de departamento ou gerência.
   * Possui permissão `SELECT` restrita apenas às views `vw_employee_publico` e `vw_projetos_maior_num_empregados`.

---

## Parte 2 – Gatilhos (Triggers) para Cenário de E-commerce (`ecommerce`)

Foram implementados gatilhos preventivos (`BEFORE`) para garantir integridade e rastreabilidade nas operações críticas do banco:

### 1. Auditoria de Exclusão de Contas (`BEFORE DELETE`)
* **Gatilho:** `trg_before_delete_usuario`
* **Tabela monitorada:** `usuarios`
* **Ação:** Antes que um usuário exclua sua conta, os valores antigos (`OLD`) são gravados automaticamente na tabela `usuarios_excluidos_log`, registrando também a data/hora da exclusão e o usuário de banco executor (`CURRENT_USER()`).

### 2. Controle e Histórico de Salário Base (`BEFORE UPDATE` e `BEFORE INSERT`)
* **Gatilho de Atualização:** `trg_before_update_salario_colaborador`
  * **Validação:** Bloqueia via `SIGNAL SQLSTATE '45000'` qualquer tentativa de atualizar o salário para um valor menor ou igual a zero.
  * **Auditoria:** Sempre que `OLD.salario_base <> NEW.salario_base`, registra automaticamente na tabela `historico_salarios_colaboradores` o salário anterior, o novo valor e a diferença calculada.
* **Gatilho de Inserção:** `trg_before_insert_colaborador`
  * **Validação e Padronização:** Valida o piso salarial mínimo antes da inserção de novos colaboradores e higieniza espaços excedentes (`TRIM`) nos campos de texto.

---

## Como Executar

1. Abra o **MySQL Workbench 8.0 CE** e conecte-se à sua instância local do MySQL.
2. Abra o arquivo **`desafio_views_triggers.sql`**.
3. Execute o script completo clicando no ícone de **raio** (ou `Ctrl + Shift + Enter`).
4. Verifique as abas de saída (*Result Grid*) com os retornos das views, os privilégios exibidos por `SHOW GRANTS` e os registros gravados nas tabelas de auditoria (`usuarios_excluidos_log` e `historico_salarios_colaboradores`).
# dio-desafio-views-e-triggers

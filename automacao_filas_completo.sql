
-- =====================================================
-- Banco: AutomacaoFilas_Saude (PostgreSQL)
-- Fonte: Projeto de Banco de Dados (usuário)
-- Versão: Completa (melhorias aplicadas)
-- =====================================================

BEGIN;

-- 1) Tipos customizados (usar CHECKs ou ENUMs)
-- Para compatibilidade mais ampla, uso VARCHAR + CHECK.

-- -----------------------------------------------------
-- 2) Tabelas base (ordem pensada para FKs)
-- -----------------------------------------------------

CREATE TABLE funcao (
    funcao_id SERIAL PRIMARY KEY,
    nome_funcao VARCHAR(50) NOT NULL UNIQUE,
    descricao TEXT
);

CREATE TABLE permissao (
    permissao_id SERIAL PRIMARY KEY,
    nome_permissao VARCHAR(100) NOT NULL UNIQUE,
    descricao TEXT
);

CREATE TABLE unidade (
    unidade_id SERIAL PRIMARY KEY,
    nome_unidade VARCHAR(150) NOT NULL,
    cnpj VARCHAR(14) UNIQUE,
    endereco_completo VARCHAR(300)
);

CREATE TABLE usuario (
    usuario_id SERIAL PRIMARY KEY,
    nome_completo VARCHAR(150) NOT NULL,
    cpf VARCHAR(11) UNIQUE,
    email VARCHAR(150) UNIQUE NOT NULL,
    senha_hash VARCHAR(300) NOT NULL,
    telefone VARCHAR(20),
    endereco VARCHAR(300),
    genero VARCHAR(20),
    data_nascimento DATE,
    tipo_usuario VARCHAR(30) NOT NULL CHECK (tipo_usuario IN ('Paciente','Profissional','Administrador')),
    ativo BOOLEAN DEFAULT TRUE,
    criado_em TIMESTAMP DEFAULT now()
);

CREATE TABLE recurso (
    recurso_id SERIAL PRIMARY KEY,
    unidade_id INT NOT NULL,
    nome_recurso VARCHAR(150) NOT NULL,
    tipo_recurso VARCHAR(30) NOT NULL CHECK (tipo_recurso IN ('Sala','Equipamento')),
    status_recurso VARCHAR(30) NOT NULL CHECK (status_recurso IN ('Disponivel','Em Uso','Manutencao')),
    UNIQUE (unidade_id, nome_recurso),
    FOREIGN KEY (unidade_id) REFERENCES unidade(unidade_id) ON DELETE CASCADE
);

CREATE TABLE prontuario (
    prontuario_id SERIAL PRIMARY KEY,
    paciente_id INT NOT NULL UNIQUE,
    historico_medico TEXT,
    alergias TEXT,
    medicamentos_em_uso TEXT,
    ultima_atualizacao TIMESTAMP DEFAULT now(),
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE
);

CREATE TABLE consulta (
    consulta_id SERIAL PRIMARY KEY,
    paciente_id INT NOT NULL,
    profissional_id INT, -- pode ser NULL no momento do agendamento
    unidade_id INT NOT NULL,
    datahora_inicio TIMESTAMP NOT NULL,
    datahora_fim TIMESTAMP,
    status_consulta VARCHAR(30) NOT NULL CHECK (status_consulta IN ('Agendada','Realizada','Cancelada','Remarcada')),
    tipo_consulta VARCHAR(30) NOT NULL CHECK (tipo_consulta IN ('Rotina','Emergencia','Telemedicina','Seguimento')),
    link_telemedicina VARCHAR(300),
    observacoes TEXT,
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE,
    FOREIGN KEY (profissional_id) REFERENCES usuario(usuario_id) ON DELETE SET NULL,
    FOREIGN KEY (unidade_id) REFERENCES unidade(unidade_id) ON DELETE CASCADE
);

CREATE TABLE triagem (
    triagem_id SERIAL PRIMARY KEY,
    paciente_id INT NOT NULL,
    consulta_id INT, -- pode existir triagem sem consulta (gera consulta depois)
    datahora_triagem TIMESTAMP DEFAULT now(),
    sintomas TEXT,
    problema_informado TEXT,
    nivel_gravidade VARCHAR(20) NOT NULL CHECK (nivel_gravidade IN ('Minima','Leve','Moderada','Grave')),
    nivel_prioridade INT NOT NULL DEFAULT 0,
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE,
    FOREIGN KEY (consulta_id) REFERENCES consulta(consulta_id) ON DELETE SET NULL
);

CREATE TABLE filaespera (
    fila_id SERIAL PRIMARY KEY,
    triagem_id INT NOT NULL UNIQUE,
    unidade_id INT NOT NULL,
    hora_entrada TIMESTAMP DEFAULT now(),
    hora_chamada TIMESTAMP,
    status_fila VARCHAR(30) NOT NULL CHECK (status_fila IN ('Aguardando','Em Atendimento','Finalizado')),
    position_estimada INT, -- campo opcional para ordenação externa
    FOREIGN KEY (triagem_id) REFERENCES triagem(triagem_id) ON DELETE CASCADE,
    FOREIGN KEY (unidade_id) REFERENCES unidade(unidade_id) ON DELETE CASCADE
);

CREATE TABLE plano_saude (
    plano_saude_id SERIAL PRIMARY KEY,
    paciente_id INT NOT NULL,
    operadora VARCHAR(150),
    numero_carteirinha VARCHAR(60),
    validade DATE,
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE,
    UNIQUE (paciente_id, numero_carteirinha)
);

CREATE TABLE prescricao (
    prescricao_id SERIAL PRIMARY KEY,
    consulta_id INT NOT NULL,
    profissional_id INT NOT NULL,
    paciente_id INT NOT NULL,
    data_emissao TIMESTAMP DEFAULT now(),
    assinatura_digital VARCHAR(300),
    validade DATE,
    observacoes TEXT,
    FOREIGN KEY (consulta_id) REFERENCES consulta(consulta_id) ON DELETE CASCADE,
    FOREIGN KEY (profissional_id) REFERENCES usuario(usuario_id) ON DELETE RESTRICT,
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE
);

CREATE TABLE medicamento (
    medicamento_id SERIAL PRIMARY KEY,
    nome_comercial VARCHAR(200) NOT NULL,
    principio_ativo VARCHAR(200),
    dosagem_padrao VARCHAR(100),
    UNIQUE (nome_comercial, dosagem_padrao)
);

CREATE TABLE prescricao_medicamento (
    prescricao_id INT NOT NULL,
    medicamento_id INT NOT NULL,
    dosagem VARCHAR(100),
    instrucoes TEXT,
    PRIMARY KEY (prescricao_id, medicamento_id),
    FOREIGN KEY (prescricao_id) REFERENCES prescricao(prescricao_id) ON DELETE CASCADE,
    FOREIGN KEY (medicamento_id) REFERENCES medicamento(medicamento_id) ON DELETE RESTRICT
);

CREATE TABLE fatura (
    fatura_id SERIAL PRIMARY KEY,
    consulta_id INT NOT NULL,
    paciente_id INT NOT NULL,
    valor DECIMAL(10,2) NOT NULL,
    data_emissao DATE DEFAULT CURRENT_DATE,
    data_vencimento DATE,
    status_pagamento VARCHAR(30) NOT NULL CHECK (status_pagamento IN ('Pendente','Pago','Atrasado')),
    metodo_pagamento VARCHAR(30) CHECK (metodo_pagamento IN ('PIX','Cartao','Boleto')) ,
    FOREIGN KEY (consulta_id) REFERENCES consulta(consulta_id) ON DELETE SET NULL,
    FOREIGN KEY (paciente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE
);

-- Entidades para autorização / papéis
CREATE TABLE usuario_funcao (
    usuario_id INT NOT NULL,
    funcao_id INT NOT NULL,
    PRIMARY KEY (usuario_id, funcao_id),
    FOREIGN KEY (usuario_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE,
    FOREIGN KEY (funcao_id) REFERENCES funcao(funcao_id) ON DELETE CASCADE
);

CREATE TABLE funcao_permissao (
    funcao_id INT NOT NULL,
    permissao_id INT NOT NULL,
    PRIMARY KEY (funcao_id, permissao_id),
    FOREIGN KEY (funcao_id) REFERENCES funcao(funcao_id) ON DELETE CASCADE,
    FOREIGN KEY (permissao_id) REFERENCES permissao(permissao_id) ON DELETE CASCADE
);

CREATE TABLE usuario_dependente (
    titular_id INT NOT NULL,
    dependente_id INT NOT NULL,
    grau_parentesco VARCHAR(50),
    permissoes_acesso VARCHAR(100),
    PRIMARY KEY (titular_id, dependente_id),
    FOREIGN KEY (titular_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE,
    FOREIGN KEY (dependente_id) REFERENCES usuario(usuario_id) ON DELETE CASCADE
);

CREATE TABLE consulta_recurso (
    consulta_id INT NOT NULL,
    recurso_id INT NOT NULL,
    PRIMARY KEY (consulta_id, recurso_id),
    FOREIGN KEY (consulta_id) REFERENCES consulta(consulta_id) ON DELETE CASCADE,
    FOREIGN KEY (recurso_id) REFERENCES recurso(recurso_id) ON DELETE RESTRICT
);

-- -----------------------------------------------------
-- 3) Índices e constraints extras (melhor performance)
-- -----------------------------------------------------
CREATE INDEX idx_consulta_paciente ON consulta(paciente_id);
CREATE INDEX idx_consulta_profissional ON consulta(profissional_id);
CREATE INDEX idx_triagem_paciente ON triagem(paciente_id);
CREATE INDEX idx_fila_unidade ON filaespera(unidade_id);

-- -----------------------------------------------------
-- 4) Inserções: pelo menos 5 registros por tabela
-- Observação: inserir em ordem respeitando FK
-- -----------------------------------------------------

-- Funções e permissões
INSERT INTO funcao (nome_funcao, descricao) VALUES
('Paciente','Usuário paciente'),
('Medico','Profissional médico'),
('Recepcionista','Atendente da recepção'),
('Administrador','Administrador do sistema'),
('Enfermeiro','Profissional de enfermagem');

INSERT INTO permissao (nome_permissao, descricao) VALUES
('EditarProntuario','Editar prontuário do paciente'),
('MarcarConsulta','Marcar consulta para paciente'),
('CancelarConsulta','Cancelar consulta'),
('VisualizarRelatorios','Visualizar relatórios'),
('GerenciarUsuarios','Gerenciar contas de usuários');

-- Unidades
INSERT INTO unidade (nome_unidade, cnpj, endereco_completo) VALUES
('Hospital Municipal Lagarto','12345678000199','Av. Principal, 1000, Lagarto - SE'),
('Clinica Santa Maria','98765432000155','R. das Flores, 200, Lagarto - SE'),
('UPA Bairro Novo','11122233000144','R. do Sossego, 50, Lagarto - SE'),
('Policlínica Central','22233344000166','Praça Central, 10, Lagarto - SE'),
('Centro de Especialidades','33344455000177','Av. Saúde, 300, Lagarto - SE');

-- Usuários (pacientes e profissionais)
INSERT INTO usuario (nome_completo, cpf, email, senha_hash, telefone, endereco, genero, data_nascimento, tipo_usuario) VALUES
('Ana Costa','11122233344','ana.costa@gmail.com','hash_ana','79990001122','Rua A, 10','Feminino','1990-05-10','Paciente'),
('Joao Silva','22233344455','joao.silva@gmail.com','hash_joao','79991112233','Rua B, 20','Masculino','1985-03-12','Paciente'),
('Dr. Carlos Menezes','33344455566','c.menezes@hospital.com','hash_carlos','79992223344','Av. Medica, 50','Masculino','1978-11-02','Profissional'),
('Marina Rocha','44455566677','marina.rocha@gmail.com','hash_marina','79993334455','Rua C, 30','Feminino','1992-08-20','Paciente'),
('Dra. Beatriz Alves','55566677788','beatriz.alves@clinicamail.com','hash_beatriz','79994445566','Av. Saude, 5','Feminino','1982-02-28','Profissional');

-- Recursos (salas e equipamentos)
INSERT INTO recurso (unidade_id, nome_recurso, tipo_recurso, status_recurso) VALUES
(1,'Sala 01','Sala','Disponivel'),
(1,'Equipamento Raio-X','Equipamento','Manutencao'),
(2,'Sala 02','Sala','Disponivel'),
(3,'Sala Emergencia','Sala','Em Uso'),
(4,'Sala 03','Sala','Disponivel');

-- Prontuários
INSERT INTO prontuario (paciente_id, historico_medico, alergias, medicamentos_em_uso) VALUES
(1,'Diabetes tipo 2','Nenhuma','Metformina 500mg'),
(2,'Hipertensao','AAS','Losartana 50mg'),
(4,'Asma leve','N/A','Salbutamol inalatório'),
(5,'Gastrite','Alergia ao Ibuprofeno','Omeprazol 20mg'),
(3,'Ex-medico paciente exemplo','Nenhuma','N/A');

-- Consultas
INSERT INTO consulta (paciente_id, profissional_id, unidade_id, datahora_inicio, datahora_fim, status_consulta, tipo_consulta, link_telemedicina) VALUES
(1,3,1,'2025-10-01 09:00','2025-10-01 09:30','Agendada','Rotina',NULL),
(2,5,2,'2025-10-01 10:00','2025-10-01 10:20','Agendada','Telemedicina','https://telemed.example/abc'),
(4,NULL,3,'2025-10-02 14:00',NULL,'Agendada','Emergencia',NULL),
(1,3,1,'2025-09-20 08:00','2025-09-20 08:30','Realizada','Rotina',NULL),
(2,5,2,'2025-09-21 11:00','2025-09-21 11:30','Realizada','Telemedicina','https://telemed.example/def');

-- Triagens
INSERT INTO triagem (paciente_id, consulta_id, datahora_triagem, sintomas, problema_informado, nivel_gravidade, nivel_prioridade) VALUES
(1,1,'2025-10-01 08:45','Febre, dor de cabeça','Febre persistente','Moderada',60),
(2,2,'2025-10-01 09:30','Tosse e dor de garganta','Tosse forte','Leve',30),
(4,3,'2025-10-02 13:40','Dor abdominal intensa','Dor forte','Grave',100),
(1,4,'2025-09-20 07:45','Rotina de acompanhamento','Sem novidade','Minima',10),
(2,5,'2025-09-21 10:40','Dúvidas pós-consulta','Seguimento por exame','Minima',5);

-- Fila de espera
INSERT INTO filaespera (triagem_id, unidade_id, hora_entrada, status_fila, position_estimada) VALUES
(1,1,'2025-10-01 08:50','Aguardando',1),
(2,2,'2025-10-01 09:35','Aguardando',2),
(3,3,'2025-10-02 13:45','Aguardando',1),
(4,1,'2025-09-20 07:50','Finalizado',5),
(5,2,'2025-09-21 10:45','Finalizado',6);

-- Planos de saúde
INSERT INTO plano_saude (paciente_id, operadora, numero_carteirinha, validade) VALUES
(1,'SaudeMais','PL123456','2026-12-31'),
(2,'VivaSaude','VS987654','2025-11-30'),
(4,'RedeSaude','RS111222','2027-01-15'),
(5,'CliniCare','CC333444','2025-08-01'),
(3,'SeguroMed','SM555666','2028-05-20');

-- Prescrições
INSERT INTO prescricao (consulta_id, profissional_id, paciente_id, data_emissao, assinatura_digital, validade, observacoes) VALUES
(4,3,1,'2025-09-20 08:35','assinatura_hash_1','2025-10-20','Acompanhamento de rotina'),
(5,5,2,'2025-09-21 11:10','assinatura_hash_2','2025-10-21','Teleconsulta - recomendacoes'),
(1,3,1,'2025-10-01 09:10','assinatura_hash_3','2025-11-01','Prescricao provisoria'),
(2,5,2,'2025-10-01 10:10','assinatura_hash_4','2025-11-01','Suporte sintomatico'),
(3,3,4,'2025-10-02 14:15','assinatura_hash_5','2025-10-30','Emergencia - avaliar exames');

-- Medicamentos
INSERT INTO medicamento (nome_comercial, principio_ativo, dosagem_padrao) VALUES
('Metformina','Cloridrato de Metformina','500mg'),
('Losartana','Losartana Potássica','50mg'),
('Omeprazol','Omeprazol Sódico','20mg'),
('Salbutamol','Salbutamol','2mg/ml'),
('Paracetamol','Paracetamol','500mg');

-- PrescricaoMedicamento (associativa)
INSERT INTO prescricao_medicamento (prescricao_id, medicamento_id, dosagem, instrucoes) VALUES
(1,1,'1 comprimido 2x/dia','Tomar após refeição'),
(2,5,'1 comprimido 6/6h','Se dor >= 4'),
(3,1,'1 comprimido 1x/dia','Acompanhar glicemia'),
(4,5,'1 comprimido 6/6h','Se febre'),
(5,2,'1 comprimido 1x/dia','Pressão arterial alta');

-- Faturas
INSERT INTO fatura (consulta_id, paciente_id, valor, data_emissao, data_vencimento, status_pagamento, metodo_pagamento) VALUES
(1,1,120.00,'2025-10-01','2025-10-10','Pendente','PIX'),
(2,2,80.00,'2025-10-01','2025-10-10','Pendente','Cartao'),
(4,1,150.00,'2025-09-20','2025-09-30','Pago','Boleto'),
(5,2,100.00,'2025-09-21','2025-09-30','Pago','PIX'),
(3,4,200.00,'2025-10-02','2025-10-12','Pendente','Cartao');

-- Usuario-Funcao (atribuição de papéis)
INSERT INTO usuario_funcao (usuario_id, funcao_id) VALUES
(1,1), -- Ana: Paciente
(2,1),
(3,2), -- Dr. Carlos: Médico
(5,2), -- Dra. Beatriz: Médico
(4,1); -- Marina: Paciente

-- Funcao-Permissao
INSERT INTO funcao_permissao (funcao_id, permissao_id) VALUES
(2,1), -- Medico -> EditarProntuario
(1,2), -- Paciente -> MarcarConsulta
(3,3), -- Recepcionista -> CancelarConsulta
(4,4), -- Admin -> VisualizarRelatorios
(4,5); -- Admin -> GerenciarUsuarios

-- Usuario-Dependente
INSERT INTO usuario_dependente (titular_id, dependente_id, grau_parentesco, permissoes_acesso) VALUES
(1,4,'Mae/Filho','Total'), -- Ana cuida de Marina (exemplo)
(2,4,'Pai/Filho','Agendamento'),
(3,1,'Responsavel','Leitura');

-- Consulta-Recurso
INSERT INTO consulta_recurso (consulta_id, recurso_id) VALUES
(1,1),
(4,1),
(2,3),
(3,4),
(5,3);

-- -----------------------------------------------------
-- 5) Exemplos de UPDATE e DELETE (uma operação por tabela / mais quando cabe)
-- -----------------------------------------------------

-- usuario: atualizar telefone
UPDATE usuario SET telefone = '79990009999' WHERE usuario_id = 1;

-- usuario: deletar (exemplo) - se usuário for excluído, cascata nas FK
DELETE FROM usuario WHERE usuario_id = 99; -- id hipotético (não fará nada se não existir)

-- unidade: atualizar endereço
UPDATE unidade SET endereco_completo = 'Av. Principal, 1000 - Sala 2' WHERE unidade_id = 1;

-- recurso: alterar status
UPDATE recurso SET status_recurso = 'Em Uso' WHERE recurso_id = 1;

-- prontuario: adicionar alergia
UPDATE prontuario SET alergias = 'Penicilina' WHERE prontuario_id = 1;

-- consulta: reagendar
UPDATE consulta SET datahora_inicio = '2025-10-01 09:30', datahora_fim = '2025-10-01 10:00', status_consulta = 'Remarcada' WHERE consulta_id = 1;

-- triagem: atualizar prioridade
UPDATE triagem SET nivel_prioridade = 80, nivel_gravidade = 'Grave' WHERE triagem_id = 1;

-- filaespera: marcar chamado
UPDATE filaespera SET hora_chamada = now(), status_fila = 'Em Atendimento' WHERE fila_id = 1;

-- plano_saude: atualizar validade
UPDATE plano_saude SET validade = '2027-12-31' WHERE plano_saude_id = 1;

-- prescricao: alterar observacoes
UPDATE prescricao SET observacoes = 'Ajuste pos-consulta' WHERE prescricao_id = 1;

-- medicamento: corrigir nome
UPDATE medicamento SET nome_comercial = 'Metformina XR' WHERE medicamento_id = 1;

-- prescricao_medicamento: atualizar instrucoes
UPDATE prescricao_medicamento SET instrucoes = 'Tomar com agua' WHERE prescricao_id = 1 AND medicamento_id = 1;

-- fatura: registrar pagamento
UPDATE fatura SET status_pagamento = 'Pago', data_vencimento = '2025-10-01' WHERE fatura_id = 1;

-- usuario_funcao: remover papel
DELETE FROM usuario_funcao WHERE usuario_id = 4 AND funcao_id = 2; -- exemplo

-- funcao_permissao: remover permissão
DELETE FROM funcao_permissao WHERE funcao_id = 3 AND permissao_id = 3; -- exemplo

-- usuario_dependente: remover vínculo
DELETE FROM usuario_dependente WHERE titular_id = 2 AND dependente_id = 4;

-- consulta_recurso: liberar recurso
DELETE FROM consulta_recurso WHERE consulta_id = 5 AND recurso_id = 3;

-- prescricao: excluir prescricao (isto apagará prescricao_medicamento por cascade)
DELETE FROM prescricao WHERE prescricao_id = 999; -- id hipotético; sem efeito se não existir

-- medicamento: excluir medicamento (restringido se vinculado)
DELETE FROM medicamento WHERE medicamento_id = 999; -- hipotético

-- -----------------------------------------------------
-- 6) Consultas (SELECT) — 10 consultas importantes para análise
-- -----------------------------------------------------

-- 1) Listar consultas agendadas para uma unidade num intervalo de datas, ordenadas por horário
SELECT c.consulta_id, u.nome_completo AS paciente, p.nome_completo AS profissional, c.datahora_inicio, c.status_consulta
FROM consulta c
JOIN usuario u ON u.usuario_id = c.paciente_id
LEFT JOIN usuario p ON p.usuario_id = c.profissional_id
WHERE c.unidade_id = 1
  AND c.datahora_inicio BETWEEN '2025-10-01 00:00' AND '2025-10-31 23:59'
ORDER BY c.datahora_inicio ASC;

-- 2) Listar pacientes em fila de espera ordenados por prioridade (nivel_prioridade desc)
SELECT f.fila_id, u.usuario_id, u.nome_completo, t.nivel_prioridade, f.hora_entrada, f.status_fila
FROM filaespera f
JOIN triagem t ON t.triagem_id = f.triagem_id
JOIN usuario u ON u.usuario_id = t.paciente_id
WHERE f.unidade_id = 1
ORDER BY t.nivel_prioridade DESC, f.hora_entrada ASC;

-- 3) Consultas por profissional com contagem de consultas realizadas no mês
SELECT p.usuario_id AS profissional_id, p.nome_completo, COUNT(*) AS consultas_realizadas
FROM consulta c
JOIN usuario p ON p.usuario_id = c.profissional_id
WHERE c.status_consulta = 'Realizada' AND date_trunc('month', c.datahora_inicio) = date_trunc('month', CURRENT_DATE)
GROUP BY p.usuario_id, p.nome_completo
ORDER BY consultas_realizadas DESC;

-- 4) Pacientes com plano de saúde expirando nos próximos 60 dias
SELECT u.usuario_id, u.nome_completo, ps.operadora, ps.numero_carteirinha, ps.validade
FROM plano_saude ps
JOIN usuario u ON u.usuario_id = ps.paciente_id
WHERE ps.validade BETWEEN CURRENT_DATE AND (CURRENT_DATE + INTERVAL '60 days')
ORDER BY ps.validade ASC;

-- 5) Medicamentos mais prescritos (top 5) — junta prescricao_medicamento e medicamento
SELECT m.medicamento_id, m.nome_comercial, COUNT(*) AS vezes_prescrito
FROM prescricao_medicamento pm
JOIN medicamento m ON m.medicamento_id = pm.medicamento_id
GROUP BY m.medicamento_id, m.nome_comercial
ORDER BY vezes_prescrito DESC
LIMIT 5;

-- 6) Tempo médio de espera (hora_chamada - hora_entrada) por unidade (em minutos)
SELECT f.unidade_id, AVG(EXTRACT(EPOCH FROM (f.hora_chamada - f.hora_entrada))/60) AS media_minutos
FROM filaespera f
WHERE f.hora_chamada IS NOT NULL
GROUP BY f.unidade_id;

-- 7) Histórico de atendimento de um paciente específico (consultas + prescrição + prontuário)
SELECT c.consulta_id, c.datahora_inicio, c.status_consulta, pr.prescricao_id, pr.data_emissao, pr.observacoes, pt.historico_medico
FROM consulta c
LEFT JOIN prescricao pr ON pr.consulta_id = c.consulta_id
LEFT JOIN prontuario pt ON pt.paciente_id = c.paciente_id
WHERE c.paciente_id = 1
ORDER BY c.datahora_inicio DESC;

-- 8) Lista de recursos ocupados agora (status 'Em Uso')
SELECT r.recurso_id, r.nome_recurso, r.tipo_recurso, u.nome_unidade
FROM recurso r
JOIN unidade u ON u.unidade_id = r.unidade_id
WHERE r.status_recurso = 'Em Uso';

-- 9) Relatório de faturamento por unidade em um período
SELECT un.unidade_id, un.nome_unidade, SUM(f.valor) AS total_faturado, COUNT(f.fatura_id) AS n_faturas
FROM fatura f
JOIN consulta c ON c.consulta_id = f.consulta_id
JOIN unidade un ON un.unidade_id = c.unidade_id
WHERE f.data_emissao BETWEEN '2025-09-01' AND '2025-10-31'
GROUP BY un.unidade_id, un.nome_unidade
ORDER BY total_faturado DESC;

-- 10) Usuários com seus papéis (funções) — util para controle de acesso
SELECT u.usuario_id, u.nome_completo, array_agg(f.nome_funcao) AS funcoes
FROM usuario u
LEFT JOIN usuario_funcao uf ON uf.usuario_id = u.usuario_id
LEFT JOIN funcao f ON f.funcao_id = uf.funcao_id
GROUP BY u.usuario_id, u.nome_completo
ORDER BY u.nome_completo;

COMMIT;

-- =====================================================
-- FIM DO SCRIPT
-- =====================================================

-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Tempo de geração: 25/11/2025 às 12:23
-- Versão do servidor: 10.4.32-MariaDB
-- Versão do PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Banco de dados: `rede_social_acme`
--
CREATE DATABASE IF NOT EXISTS `rede_social_acme` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE `rede_social_acme`;

-- --------------------------------------------------------

--
-- Estrutura para tabela `acoes`
--

DROP TABLE IF EXISTS `acoes`;
CREATE TABLE `acoes` (
  `AC_ID` int(10) UNSIGNED NOT NULL,
  `AC_DESCRICAO` varchar(20) NOT NULL,
  `AC_IMAGEM` blob DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Despejando dados para a tabela `acoes`
--

INSERT DELAYED IGNORE INTO `acoes` (`AC_ID`, `AC_DESCRICAO`, `AC_IMAGEM`) VALUES
(1, 'Amei', NULL),
(2, 'Curtida', NULL),
(3, 'Engraçado', NULL),
(4, 'Triste', NULL),
(5, 'Nervoso', NULL);

-- --------------------------------------------------------

--
-- Estrutura para tabela `acoes_mensagem`
--

DROP TABLE IF EXISTS `acoes_mensagem`;
CREATE TABLE `acoes_mensagem` (
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `AC_ID` int(10) UNSIGNED NOT NULL,
  `MENS_ID` int(10) UNSIGNED NOT NULL,
  `AM_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `acoes_mensagem`
--
DROP TRIGGER IF EXISTS `Tgr_Notifica_AcoesMens`;
DELIMITER $$
CREATE TRIGGER `Tgr_Notifica_AcoesMens` AFTER INSERT ON `acoes_mensagem` FOR EACH ROW BEGIN
	
    DECLARE autor_mensagem int unsigned;
    
    SELECT REMETENT_ID INTO autor_mensagem
    FROM mensagens WHERE MENS_ID = New.MENS_ID;
    
    IF New.USU_ID <> autor_mensagem THEN
    	INSERT INTO notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA)
        values(autor_mensagem, New.USU_ID, 'RESPOSTA_A_COMENTARIO', 'COMENTARIO', New.MENS_ID);
    END IF;

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `acoes_publicacoes`
--

DROP TABLE IF EXISTS `acoes_publicacoes`;
CREATE TABLE `acoes_publicacoes` (
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `AC_ID` int(10) UNSIGNED NOT NULL,
  `PUB_ID` int(10) UNSIGNED NOT NULL,
  `AP_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `acoes_publicacoes`
--
DROP TRIGGER IF EXISTS `Tgr_Notifica_AcoesPub`;
DELIMITER $$
CREATE TRIGGER `Tgr_Notifica_AcoesPub` AFTER INSERT ON `acoes_publicacoes` FOR EACH ROW BEGIN
	
    DECLARE autor_pub int unsigned;
    
    SELECT USU_ID INTO autor_pub
    FROM publicacoes WHERE PUB_ID = New.PUB_ID;
    
    IF New.USU_ID <> autor_pub THEN
    	INSERT INTO notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA)
        values(autor_pub, New.USU_ID, 'ACAO_EM_PUBLICACAO', 'PUBLICACAO', New.AC_ID);
    END IF;

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `comentarios_publicacao`
--

DROP TABLE IF EXISTS `comentarios_publicacao`;
CREATE TABLE `comentarios_publicacao` (
  `COMENTARIO_ID` int(10) UNSIGNED NOT NULL,
  `PUB_ID` int(10) UNSIGNED NOT NULL,
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `CP_TEXTO` varchar(255) NOT NULL,
  `CP_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `comentarios_publicacao`
--
DROP TRIGGER IF EXISTS `Tgr_Contador_DeleteComent`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_DeleteComent` AFTER DELETE ON `comentarios_publicacao` FOR EACH ROW BEGIN

	UPDATE historico_usuario SET TOTAL_COMENT = TOTAL_COMENT - 1 WHERE USU_ID = Old.USU_ID;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Contador_InsereComent`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_InsereComent` AFTER INSERT ON `comentarios_publicacao` FOR EACH ROW BEGIN

	INSERT INTO historico_usuario(USU_ID, TOTAL_COMENT) values(New.USU_ID, 1)
    ON DUPLICATE KEY UPDATE TOTAL_COMENT = TOTAL_COMENT + 1;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Notificacao_Comentario_pub`;
DELIMITER $$
CREATE TRIGGER `Tgr_Notificacao_Comentario_pub` AFTER INSERT ON `comentarios_publicacao` FOR EACH ROW BEGIN
	
    DECLARE autor_pub int UNSIGNED;
    
    SELECT USU_ID INTO autor_pub
    FROM PUBLICACOES
    WHERE PUB_ID = New.PUB_ID;
    
    IF New.USU_ID <> autor_pub THEN
    	INSERT INTO notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA)
        values(
        	autor_pub,
            New.USU_ID,
            'COMENTARIO_EM_PUBLICACAO',
            'PUBLICACAO',
            New.PUB_ID
        );
    END IF;
END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Trg_Verifica_usuario_comentario`;
DELIMITER $$
CREATE TRIGGER `Trg_Verifica_usuario_comentario` BEFORE INSERT ON `comentarios_publicacao` FOR EACH ROW BEGIN

	DECLARE status_user varchar(2);

	SELECT USU_STATUS INTO status_user
    FROM usuario WHERE USU_ID = New.USU_ID;
    
    IF status_user = "IN" OR status_user = "BL" THEN
    	 SIGNAL SQLSTATE '45000'
         SET MESSAGE_TEXT = 'Ação não permitida: O usuário está Inativo ou Bloqueado.';
    END IF;

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `contatos`
--

DROP TABLE IF EXISTS `contatos`;
CREATE TABLE `contatos` (
  `USUARIO_1` int(10) UNSIGNED NOT NULL,
  `USUARIO_2` int(10) UNSIGNED NOT NULL,
  `CON_TIPO` varchar(10) DEFAULT NULL COMMENT 'Ex: Amigo, Família',
  `DATA_INICIO` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `convites_grupo`
--

DROP TABLE IF EXISTS `convites_grupo`;
CREATE TABLE `convites_grupo` (
  `CONVITE_ID` int(10) UNSIGNED NOT NULL,
  `REMETENTE_ID` int(10) UNSIGNED NOT NULL,
  `CONVIDADO_ID` int(10) UNSIGNED NOT NULL,
  `GRU_ID` int(10) UNSIGNED NOT NULL,
  `CON_STATUS` varchar(10) NOT NULL DEFAULT 'Pendente' COMMENT 'Pendente, Aceito, Recusado',
  `CON_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `convites_usuario`
--

DROP TABLE IF EXISTS `convites_usuario`;
CREATE TABLE `convites_usuario` (
  `CONVITE_ID` int(10) UNSIGNED NOT NULL,
  `REMETENTE_ID` int(10) UNSIGNED NOT NULL,
  `DESTINATARIO_ID` int(10) UNSIGNED NOT NULL,
  `CON_STATUS` varchar(10) NOT NULL DEFAULT 'Pendente' COMMENT 'Pendente, Aceito, Recusado',
  `CON_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `convites_usuario`
--
DROP TRIGGER IF EXISTS `Tgr_ConviteAceito`;
DELIMITER $$
CREATE TRIGGER `Tgr_ConviteAceito` AFTER UPDATE ON `convites_usuario` FOR EACH ROW BEGIN
	IF New.CON_STATUS = "Aceito" AND Old.CON_STATUS <> "Aceito" THEN
    	insert into contatos(USUARIO_1, USUARIO_2, CON_TIPO) values(New.DESTINATARIO_ID, New.REMETENTE_ID, "Amigo");
        insert into notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA)
        values(New.DESTINATARIO_ID, New.REMETENTE_ID,
              'AMIZADE_ACEITA', 'USUARIO',
               New.CONVITE_ID);
    END IF;
END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Notifica_Convite_Amigo`;
DELIMITER $$
CREATE TRIGGER `Tgr_Notifica_Convite_Amigo` AFTER INSERT ON `convites_usuario` FOR EACH ROW BEGIN
		insert into notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA)
        values(New.DESTINATARIO_ID, New.REMETENTE_ID,
               'CONVITE_AMIZADE', 'USUARIO',
               New.CONVITE_ID);
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `grupos`
--

DROP TABLE IF EXISTS `grupos`;
CREATE TABLE `grupos` (
  `GRU_ID` int(10) UNSIGNED NOT NULL,
  `GRU_NOME` varchar(40) NOT NULL,
  `GRU_DESCRICAO` varchar(255) DEFAULT NULL,
  `GRU_STATUS` varchar(20) NOT NULL COMMENT 'Ex: Aberto, Fechado, Secreto',
  `DATA_CRIACAO` timestamp NOT NULL DEFAULT current_timestamp(),
  `USU_ID` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `historico_usuario`
--

DROP TABLE IF EXISTS `historico_usuario`;
CREATE TABLE `historico_usuario` (
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `TOTAL_PUB` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `TOTAL_COMENT` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `TOTAL_MENS` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `DATA_ULTIMA_AT` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Despejando dados para a tabela `historico_usuario`
--

INSERT DELAYED IGNORE INTO `historico_usuario` (`USU_ID`, `TOTAL_PUB`, `TOTAL_COMENT`, `TOTAL_MENS`, `DATA_ULTIMA_AT`) VALUES
(4, 0, 0, 0, '2025-11-03 11:48:35');

-- --------------------------------------------------------

--
-- Estrutura para tabela `mensagens`
--

DROP TABLE IF EXISTS `mensagens`;
CREATE TABLE `mensagens` (
  `MENS_ID` int(10) UNSIGNED NOT NULL,
  `REMETENT_ID` int(10) UNSIGNED NOT NULL,
  `DEST_ID` int(10) UNSIGNED NOT NULL,
  `MENS_DESCRICAO` varchar(255) NOT NULL,
  `MENS_STATUS` char(1) NOT NULL COMMENT 'Ex: E (Enviada), L (Lida)',
  `MENS_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `mensagens`
--
DROP TRIGGER IF EXISTS `Tgr_Contador_DeleteMens`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_DeleteMens` AFTER DELETE ON `mensagens` FOR EACH ROW BEGIN

	UPDATE historico_usuario SET TOTAL_MENS = TOTAL_MENS - 1 WHERE USU_ID = Old.REMETENT_ID;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Contador_InsereMens`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_InsereMens` AFTER INSERT ON `mensagens` FOR EACH ROW BEGIN

	INSERT INTO historico_usuario(USU_ID, TOTAL_MENS) values(New.REMETENT_ID, 1)
    ON DUPLICATE KEY UPDATE TOTAL_MENS = TOTAL_MENS + 1;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Notificacao_Nova_Mensagem`;
DELIMITER $$
CREATE TRIGGER `Tgr_Notificacao_Nova_Mensagem` AFTER INSERT ON `mensagens` FOR EACH ROW BEGIN

	INSERT INTO notificacao(DEST_ID, REM_ID, TIPO_NOTIFIC, TIPO_REF, ID_REFERENCIA) 
    VALUES(
    	New.DEST_ID, 
        New.REMETENT_ID, 
        'NOVA_MENSAGEM', 
        'USUARIO', 
        New.MENS_ID
    );

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Trg_Verifica_usuario_mensagem`;
DELIMITER $$
CREATE TRIGGER `Trg_Verifica_usuario_mensagem` BEFORE INSERT ON `mensagens` FOR EACH ROW BEGIN

	DECLARE status_user varchar(2);

	SELECT USU_STATUS INTO status_user
    FROM usuario WHERE USU_ID = New.REMETENT_ID;
    
    IF status_user = "IN" OR status_user = "BL" THEN
    	 SIGNAL SQLSTATE '45000'
         SET MESSAGE_TEXT = 'Ação não permitida: O usuário está Inativo ou Bloqueado.';
    END IF;

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `notificacao`
--

DROP TABLE IF EXISTS `notificacao`;
CREATE TABLE `notificacao` (
  `NOTIFICACAO_ID` bigint(20) UNSIGNED NOT NULL,
  `DEST_ID` int(10) UNSIGNED NOT NULL,
  `REM_ID` int(10) UNSIGNED NOT NULL,
  `TIPO_NOTIFIC` enum('NOVA_MENSAGEM','COMENTARIO_EM_PUBLICACAO','RESPOSTA_A_COMENTARIO','ACAO_EM_PUBLICACAO','CONVITE_AMIZADE','AMIZADE_ACEITA') NOT NULL,
  `TIPO_REF` enum('PUBLICACAO','COMENTARIO','USUARIO') NOT NULL,
  `ID_REFERENCIA` bigint(20) UNSIGNED DEFAULT NULL,
  `STATUS_LEITURA` char(1) NOT NULL DEFAULT 'N' COMMENT 'N = Não lida, L = Lida',
  `DATA_CRIACAO` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Estrutura para tabela `publicacoes`
--

DROP TABLE IF EXISTS `publicacoes`;
CREATE TABLE `publicacoes` (
  `PUB_ID` int(10) UNSIGNED NOT NULL,
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `PUB_TEXTO` text DEFAULT NULL,
  `PUB_DATA` timestamp NOT NULL DEFAULT current_timestamp(),
  `PUB_STATUS` char(1) NOT NULL COMMENT 'Ex: A (Ativa), D (Deletada)'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Acionadores `publicacoes`
--
DROP TRIGGER IF EXISTS `Tgr_Contador_DeletePub`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_DeletePub` AFTER DELETE ON `publicacoes` FOR EACH ROW BEGIN

	UPDATE historico_usuario SET TOTAL_PUB = TOTAL_PUB - 1 WHERE USU_ID = Old.USU_ID;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Tgr_Contador_InserePub`;
DELIMITER $$
CREATE TRIGGER `Tgr_Contador_InserePub` AFTER INSERT ON `publicacoes` FOR EACH ROW BEGIN

	INSERT INTO historico_usuario(USU_ID, TOTAL_PUB) values(New.USU_ID, 1)
    ON DUPLICATE KEY UPDATE TOTAL_PUB = TOTAL_PUB + 1;

END
$$
DELIMITER ;
DROP TRIGGER IF EXISTS `Trg_Verifica_usuario`;
DELIMITER $$
CREATE TRIGGER `Trg_Verifica_usuario` BEFORE INSERT ON `publicacoes` FOR EACH ROW BEGIN

	DECLARE status_user varchar(2);

	SELECT USU_STATUS INTO status_user
    FROM usuario WHERE USU_ID = New.USU_ID;
    
    IF status_user = "IN" OR status_user = "BL" THEN
    	 SIGNAL SQLSTATE '45000'
         SET MESSAGE_TEXT = 'Ação não permitida: O usuário está Inativo ou Bloqueado.';
    END IF;

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `usuario`
--

DROP TABLE IF EXISTS `usuario`;
CREATE TABLE `usuario` (
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `USU_NOME` varchar(40) NOT NULL,
  `USU_APELIDO` varchar(20) NOT NULL,
  `USU_DATANASC` date NOT NULL,
  `USU_GENERO` varchar(15) DEFAULT NULL,
  `USU_STATUS` varchar(2) NOT NULL DEFAULT 'AT' COMMENT 'Ex: AT (Ativo), IN (Inativo), BL (Bloqueado)',
  `DATA_CADASTRO` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Despejando dados para a tabela `usuario`
--

INSERT DELAYED IGNORE INTO `usuario` (`USU_ID`, `USU_NOME`, `USU_APELIDO`, `USU_DATANASC`, `USU_GENERO`, `USU_STATUS`, `DATA_CADASTRO`) VALUES
(4, 'Matheus', 'MATH', '2003-10-14', 'Masculino', 'AT', '2025-11-03 11:43:11');

--
-- Acionadores `usuario`
--
DROP TRIGGER IF EXISTS `Tgr_Criar_Historico`;
DELIMITER $$
CREATE TRIGGER `Tgr_Criar_Historico` AFTER INSERT ON `usuario` FOR EACH ROW BEGIN

	Insert into historico_usuario(USU_ID) values(New.USU_ID);

END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Estrutura para tabela `usuario_grupo`
--

DROP TABLE IF EXISTS `usuario_grupo`;
CREATE TABLE `usuario_grupo` (
  `USU_ID` int(10) UNSIGNED NOT NULL,
  `GRU_ID` int(10) UNSIGNED NOT NULL,
  `UG_STATUS` varchar(2) NOT NULL COMMENT 'Ex: MB (Membro), AD (Admin)',
  `UG_DATA` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Índices para tabelas despejadas
--

--
-- Índices de tabela `acoes`
--
ALTER TABLE `acoes`
  ADD PRIMARY KEY (`AC_ID`),
  ADD UNIQUE KEY `AC_DESCRICAO` (`AC_DESCRICAO`);

--
-- Índices de tabela `acoes_mensagem`
--
ALTER TABLE `acoes_mensagem`
  ADD PRIMARY KEY (`USU_ID`,`MENS_ID`,`AC_ID`),
  ADD KEY `AC_ID` (`AC_ID`),
  ADD KEY `MENS_ID` (`MENS_ID`);

--
-- Índices de tabela `acoes_publicacoes`
--
ALTER TABLE `acoes_publicacoes`
  ADD PRIMARY KEY (`USU_ID`,`PUB_ID`),
  ADD KEY `AC_ID` (`AC_ID`),
  ADD KEY `PUB_ID` (`PUB_ID`);

--
-- Índices de tabela `comentarios_publicacao`
--
ALTER TABLE `comentarios_publicacao`
  ADD PRIMARY KEY (`COMENTARIO_ID`),
  ADD KEY `PUB_ID` (`PUB_ID`),
  ADD KEY `USU_ID` (`USU_ID`);

--
-- Índices de tabela `contatos`
--
ALTER TABLE `contatos`
  ADD PRIMARY KEY (`USUARIO_1`,`USUARIO_2`),
  ADD KEY `USUARIO_2` (`USUARIO_2`);

--
-- Índices de tabela `convites_grupo`
--
ALTER TABLE `convites_grupo`
  ADD PRIMARY KEY (`CONVITE_ID`),
  ADD UNIQUE KEY `uq_convite_grupo` (`CONVIDADO_ID`,`GRU_ID`),
  ADD KEY `REMETENTE_ID` (`REMETENTE_ID`),
  ADD KEY `GRU_ID` (`GRU_ID`);

--
-- Índices de tabela `convites_usuario`
--
ALTER TABLE `convites_usuario`
  ADD PRIMARY KEY (`CONVITE_ID`),
  ADD UNIQUE KEY `uq_convite_usuario` (`REMETENTE_ID`,`DESTINATARIO_ID`),
  ADD KEY `DESTINATARIO_ID` (`DESTINATARIO_ID`);

--
-- Índices de tabela `grupos`
--
ALTER TABLE `grupos`
  ADD PRIMARY KEY (`GRU_ID`),
  ADD KEY `CRIADOR_USU_ID` (`USU_ID`);

--
-- Índices de tabela `historico_usuario`
--
ALTER TABLE `historico_usuario`
  ADD PRIMARY KEY (`USU_ID`);

--
-- Índices de tabela `mensagens`
--
ALTER TABLE `mensagens`
  ADD PRIMARY KEY (`MENS_ID`),
  ADD KEY `REMETENT_ID` (`REMETENT_ID`),
  ADD KEY `DEST_ID` (`DEST_ID`);

--
-- Índices de tabela `notificacao`
--
ALTER TABLE `notificacao`
  ADD PRIMARY KEY (`NOTIFICACAO_ID`),
  ADD KEY `REM_ID` (`REM_ID`),
  ADD KEY `idx_notificacoes_usuario` (`DEST_ID`,`STATUS_LEITURA`);

--
-- Índices de tabela `publicacoes`
--
ALTER TABLE `publicacoes`
  ADD PRIMARY KEY (`PUB_ID`),
  ADD KEY `USU_ID` (`USU_ID`);

--
-- Índices de tabela `usuario`
--
ALTER TABLE `usuario`
  ADD PRIMARY KEY (`USU_ID`);

--
-- Índices de tabela `usuario_grupo`
--
ALTER TABLE `usuario_grupo`
  ADD PRIMARY KEY (`USU_ID`,`GRU_ID`),
  ADD KEY `GRU_ID` (`GRU_ID`);

--
-- AUTO_INCREMENT para tabelas despejadas
--

--
-- AUTO_INCREMENT de tabela `acoes`
--
ALTER TABLE `acoes`
  MODIFY `AC_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- AUTO_INCREMENT de tabela `comentarios_publicacao`
--
ALTER TABLE `comentarios_publicacao`
  MODIFY `COMENTARIO_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT de tabela `convites_grupo`
--
ALTER TABLE `convites_grupo`
  MODIFY `CONVITE_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `convites_usuario`
--
ALTER TABLE `convites_usuario`
  MODIFY `CONVITE_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT de tabela `grupos`
--
ALTER TABLE `grupos`
  MODIFY `GRU_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT de tabela `mensagens`
--
ALTER TABLE `mensagens`
  MODIFY `MENS_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT de tabela `notificacao`
--
ALTER TABLE `notificacao`
  MODIFY `NOTIFICACAO_ID` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT de tabela `publicacoes`
--
ALTER TABLE `publicacoes`
  MODIFY `PUB_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT de tabela `usuario`
--
ALTER TABLE `usuario`
  MODIFY `USU_ID` int(10) UNSIGNED NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- Restrições para tabelas despejadas
--

--
-- Restrições para tabelas `acoes_mensagem`
--
ALTER TABLE `acoes_mensagem`
  ADD CONSTRAINT `acoes_mensagem_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `acoes_mensagem_ibfk_2` FOREIGN KEY (`AC_ID`) REFERENCES `acoes` (`AC_ID`),
  ADD CONSTRAINT `acoes_mensagem_ibfk_3` FOREIGN KEY (`MENS_ID`) REFERENCES `mensagens` (`MENS_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `acoes_publicacoes`
--
ALTER TABLE `acoes_publicacoes`
  ADD CONSTRAINT `acoes_publicacoes_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `acoes_publicacoes_ibfk_2` FOREIGN KEY (`AC_ID`) REFERENCES `acoes` (`AC_ID`),
  ADD CONSTRAINT `acoes_publicacoes_ibfk_3` FOREIGN KEY (`PUB_ID`) REFERENCES `publicacoes` (`PUB_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `comentarios_publicacao`
--
ALTER TABLE `comentarios_publicacao`
  ADD CONSTRAINT `comentarios_publicacao_ibfk_1` FOREIGN KEY (`PUB_ID`) REFERENCES `publicacoes` (`PUB_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `comentarios_publicacao_ibfk_2` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `contatos`
--
ALTER TABLE `contatos`
  ADD CONSTRAINT `contatos_ibfk_1` FOREIGN KEY (`USUARIO_1`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `contatos_ibfk_2` FOREIGN KEY (`USUARIO_2`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `convites_grupo`
--
ALTER TABLE `convites_grupo`
  ADD CONSTRAINT `convites_grupo_ibfk_1` FOREIGN KEY (`REMETENTE_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `convites_grupo_ibfk_2` FOREIGN KEY (`CONVIDADO_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `convites_grupo_ibfk_3` FOREIGN KEY (`GRU_ID`) REFERENCES `grupos` (`GRU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `convites_usuario`
--
ALTER TABLE `convites_usuario`
  ADD CONSTRAINT `convites_usuario_ibfk_1` FOREIGN KEY (`REMETENTE_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `convites_usuario_ibfk_2` FOREIGN KEY (`DESTINATARIO_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `grupos`
--
ALTER TABLE `grupos`
  ADD CONSTRAINT `grupos_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`);

--
-- Restrições para tabelas `historico_usuario`
--
ALTER TABLE `historico_usuario`
  ADD CONSTRAINT `historico_usuario_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `mensagens`
--
ALTER TABLE `mensagens`
  ADD CONSTRAINT `mensagens_ibfk_1` FOREIGN KEY (`REMETENT_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `mensagens_ibfk_2` FOREIGN KEY (`DEST_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `notificacao`
--
ALTER TABLE `notificacao`
  ADD CONSTRAINT `notificacao_ibfk_1` FOREIGN KEY (`DEST_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `notificacao_ibfk_2` FOREIGN KEY (`REM_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `publicacoes`
--
ALTER TABLE `publicacoes`
  ADD CONSTRAINT `publicacoes_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE;

--
-- Restrições para tabelas `usuario_grupo`
--
ALTER TABLE `usuario_grupo`
  ADD CONSTRAINT `usuario_grupo_ibfk_1` FOREIGN KEY (`USU_ID`) REFERENCES `usuario` (`USU_ID`) ON DELETE CASCADE,
  ADD CONSTRAINT `usuario_grupo_ibfk_2` FOREIGN KEY (`GRU_ID`) REFERENCES `grupos` (`GRU_ID`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

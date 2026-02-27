#-- Elementos do Grupo :
#-- Tiago Rodrigues a22004242
#-- Goncalo Pedroso a22004247
#-- Duracao de 3 min e 32 segundos 
#-- Criacao da Base Dados
CREATE DATABASE `DEISIROCKSTAR`;
USE DEISIROCKSTAR;

#-- 1 : Criar as 3 Tabelas para fazer o load dos 3 txts
CREATE TABLE load_song (
        musica_id varchar(24),
        titulo varchar(200),
        ano int(4)
);
CREATE TABLE load_song_detail (
        musica_id varchar(24),
        duracao int(10),
        letra_explicita tinyint(4),
        popularidade int(3),
        grau_dancabilidade float,
        grau_vivacidade float,
        volume_som_medio float
);
CREATE TABLE load_song_artists(
        musica_id varchar(24),
        artists varchar(600),
        artista_id int(10)
);

#-- 1: LOAD FILES
LOAD DATA INFILE '/var/lib/mysql-files/songs.txt' 
IGNORE INTO TABLE load_song
FIELDS TERMINATED BY '@'
LINES TERMINATED BY '\n';

LOAD DATA INFILE '/var/lib/mysql-files/song_artists.txt' 
IGNORE INTO TABLE load_song_artists
FIELDS TERMINATED BY '@'
LINES TERMINATED BY '\n';

LOAD DATA INFILE '/var/lib/mysql-files/song_details.txt' 
IGNORE INTO TABLE load_song_detail
FIELDS TERMINATED BY '@'
LINES TERMINATED BY '\n';

#--- 2: Criacao dos Indexes
CREATE INDEX index_musica_id_song
ON load_song(musica_id);

CREATE INDEX index_musica_id_detail
ON load_song_detail(musica_id);

CREATE INDEX index_musica_id_artists
ON load_song_artists(musica_id);


#-- 3.1 : Retirar os espacos a volta dos @
UPDATE load_song SET
musica_id = TRIM(musica_id),
titulo = TRIM(titulo),
ano = TRIM(ANO);

UPDATE load_song_artists SET
musica_id = TRIM(musica_id),
artists = TRIM(artists),
artista_id = TRIM(artista_id);

UPDATE load_song_detail SET
musica_id = TRIM(musica_id),
duracao = TRIM(duracao),
letra_explicita = TRIM(letra_explicita),
popularidade = TRIM(popularidade),
grau_dancabilidade = TRIM(grau_dancabilidade),
grau_vivacidade = TRIM(grau_vivacidade),
volume_som_medio = TRIM(volume_som_medio);

#--Pelo senso comum apagamos musicas que nao tenham titulo ou ano de publicacao
DELETE FROM load_song WHERE ano is NULL or titulo is NULL;

 #--- 3.2 e 3.3 : Retirar "'","[" e "]" dos artistas
UPDATE load_song_artists SET
artists = REPLACE(artists,"\"['",""),
artists = REPLACE(artists,"']\"",""),
artists = REPLACE(artists,"'[\"",""),
artists = REPLACE(artists,"\"]'",""),
artists = REPLACE(artists,"['",""),
artists = REPLACE(artists,"']",""),
artists = REPLACE(artists,"'[","["),
artists = REPLACE(artists,"]'","]"),
artists = REPLACE(artists,"\"[",""),
artists = REPLACE(artists,"]\"",""),
artists = REPLACE(artists,"]\"",""),
artists = REPLACE(artists,"\"'",""),
artists = REPLACE(artists,"'\"\"",""),
artists = REPLACE(artists,"'\"",""),
artists = REPLACE(artists,"\"\"\"","\""),
artists = REPLACE(artists,"\"\"",""),
artists = REPLACE(artists,"', '",",");

#-- 3.4 : Implementar um Contador de Artistas por linhas e Ordenar de Forma Decrescente pelo Contador
SELECT (LENGTH(artists) - LENGTH(REPLACE(artists,",",""))) + 1 as 'ContadorArtistas',artists, musica_id ,artista_id 
FROM load_song_artists 
ORDER BY contadorArtistas DESC;

#-- 4.1 : ENCONTRAR ID DUPLICADOS -> Musicas , DETALHES , ARTISTAS REPETIDOS
SELECT musica_id,COUNT(musica_id)
FROM load_song
GROUP BY musica_id
HAVING COUNT(musica_id) > 1;

SELECT musica_id,COUNT(musica_id)
FROM load_song_detail
GROUP BY musica_id
HAVING COUNT(musica_id) > 1;

SELECT musica_id      
FROM load_song_artists
GROUP BY musica_id
HAVING COUNT(musica_id) > 1;

#-- 4.2 : Implementar uma coluna temporaria para usar no DELETE
ALTER TABLE load_song
add id INT PRIMARY KEY AUTO_INCREMENT;

ALTER TABLE load_song_artists
add id INT PRIMARY KEY AUTO_INCREMENT;

ALTER TABLE load_song_detail
add id INT PRIMARY KEY AUTO_INCREMENT;

#-- 4.2 : Apagar Duplicados
DELETE table1 FROM load_song AS table1 
INNER JOIN load_song AS table2 
WHERE table1.id > table2.id AND table1.musica_id = table2.musica_id;

DELETE table1 FROM load_song_detail AS table1 
INNER JOIN load_song_detail AS table2 
WHERE table1.id > table2.id AND table1.musica_id = table2.musica_id;

DELETE table1 FROM load_song_artists AS table1 
INNER JOIN load_song_artists AS table2 
WHERE table1.id > table2.id AND table1.musica_id = table2.musica_id;

DROP INDEX index_musica_id_song ON load_song;

DROP INDEX index_musica_id_detail ON load_song_detail;

DROP INDEX index_musica_id_artists ON load_song_artists;

#-- 5.1: Detectar musica_id de load_song_detail que não existem em load_song 
SELECT * from load_song_detail where
load_song_detail.musica_id NOT IN(select load_song.musica_id from load_song);

#-- 5.1 : Eliminar as mesmas
delete from load_song_detail 
where musica_id NOT IN (select musica_id from load_song);

#--Pelo bom senso apagar musicas que nao existem no load_songs por artistas(as musicas sem ano e sem titulo que estao na tabela artistas eliminadas anteriormente)
SELECT * from load_song_artists where
load_song_artists.musica_id NOT IN(select load_song.musica_id from load_song);

DELETE from load_song_artists where
load_song_artists.musica_id NOT IN(select load_song.musica_id from load_song);

#-- 5.2 : Juntar a musica com o seu detalhe
select * 
from load_song 
INNER JOIN load_song_detail ON (load_song.musica_id = load_song_detail.musica_id);

#--Remover as colunas temporarias da Parte 1 usadas para eliminar duplicados
ALTER TABLE load_song_artists
DROP COLUMN id;
ALTER TABLE load_song
DROP COLUMN id;
ALTER TABLE load_song_detail
DROP COLUMN id;

#-- 5.3 : adicione a coluna artista_id e atribua valores com incrementos de 100 unidades
update load_song_artists s, (select @row_count:=0) as init
set artista_id = (@row_count:=@row_count+100);

#--Obter Artistas por Posicao -- exemplo de linhas com numero artistas pedido e retribui a posicao desejada (coloquei 2 por exemplo)
select artists, substring_index(substring_index(artists,',',@numero_virgulas),',',-1) as 'Artista da Posicao N' 
from load_song_artists, (select @numero_virgulas := 2) as init
where LENGTH(artists) - LENGTH(REPLACE(artists, ',', '')) = (@numero_virgulas-1);

#-- 5.4 : Obtem a lista completa dos artistas
drop procedure if exists artistaPosicao;
@delimiter %%%;
CREATE PROCEDURE artistaPosicao()
    NOT DETERMINISTIC
    READS SQL DATA
BEGIN
        declare x INT default 0;
        SET x = 1;
        WHILE x <= 28 DO
        select artists, musica_id , substring_index(substring_index(artists,',',@numero_virgulas),',',-1) as 'Artista da Posicao N' , artista_id + x as artista_id
        from load_song_artists, (select @numero_virgulas := x) as init
        where LENGTH(artists) - LENGTH(REPLACE(artists, ',', '')) >= (@numero_virgulas-1);
        SET x = x + 1;
        end while;
END;
%%%
@delimiter ; 
%%%
call artistaPosicao();

#--5.5 : Escrever query que mostra o artista_id com musica_id
select load_song.musica_id, artista_id
from load_song_artists 
INNER JOIN load_song ON (load_song_artists.musica_id = load_song.musica_id);

#-- 6 : Alterar 3 Tabelas do LoadFiles com NOT NULL 
ALTER TABLE load_song
ADD PRIMARY KEY (musica_id),
ADD CHECK(ano >= 1900 && ano <= 2022);

ALTER TABLE load_song_detail
ADD FOREIGN KEY (musica_id) REFERENCES load_song(musica_id),
MODIFY duracao int(10) NOT NULL,
MODIFY letra_explicita tinyint(4) NOT NULL,
MODIFY popularidade int(3) NOT NULL;

ALTER TABLE load_song_artists
ADD PRIMARY KEY (artista_id);

#-- 6:  Criar as restantes tabelas
CREATE TABLE tipo_contribuicao (
        id varchar(6),
        descricao varchar(100) NOT NULL,
        PRIMARY KEY (id)
);
CREATE TABLE artista (
        id int(10) unsigned ,
        nome_artistico varchar(250),
        nome_real varchar(250),
        data_nascimento int(11),
        biografia varchar(10000),
        PRIMARY KEY(id)
);
CREATE TABLE rotulo(
    id varchar(6) not null,
    descricao varchar(200),
    primary key(id)
);
CREATE TABLE rotulo_artista(
    artista_id int(10) unsigned not null,
    rotulo_id varchar(6) not null,
    foreign key(artista_id) references artista(id),
    foreign key(rotulo_id) references rotulo(id)
);
CREATE TABLE musica(
        id varchar(22),
        titulo varchar(200) NOT NULL,
        ano int(4) NOT NULL,
        duracao int(10),
        letra_explicita tinyint(4),
        popularidade int(3),
        grau_dancabilidade double,
        grau_vivacidade double,
        volume_som_medio double,
        PRIMARY KEY(id)
);
CREATE TABLE musica_relacionada(
    musica_id1 varchar(22) not null,
    musica_id2 varchar(22) not null,
    descricao varchar(10000),
    foreign key(musica_id1) references musica(id),
    foreign key(musica_id2) references musica(id)
);
CREATE TABLE album(
    id int(10) unsigned not null,
    nome varchar(200),
    data_lancamento int(4),
    primary key(id)
);
CREATE TABLE faixa(
    musica_id varchar(22) not null,
    album_id int(10) unsigned not null,
    posicao int(3),
    descricao varchar(10000),
    foreign key(musica_id) references musica(id),
    foreign key(album_id) references album(id)
);

CREATE TABLE contribuicao_artista(
    artista_id int(10) unsigned not null,
    musica_id varchar(22) not null,
    tipo_contribuicao_id varchar(6) not null,
    descricao varchar(10000),
    foreign key(artista_id) references artista(id),
    foreign key(musica_id) references musica(id),
    foreign key(tipo_contribuicao_id) references tipo_contribuicao(id)
);

CREATE TABLE rotulo_musica(
    musica_id varchar(22) not null,
    rotulo_id varchar(6) not null,
    foreign key(musica_id) references musica(id),
    foreign key(rotulo_id) references rotulo(id)
);
#--7 : Inserir dados na tabela musica executando o query que junta load_song com load_song_detail
INSERT INTO musica
SELECT load_song.musica_id,load_song.titulo,load_song.ano,load_song_detail.duracao,load_song_detail.letra_explicita,load_song_detail.popularidade,load_song_detail.grau_dancabilidade,load_song_detail.grau_vivacidade ,load_song_detail.volume_som_medio
FROM load_song
INNER JOIN load_song_detail ON(load_song.musica_id = load_song_detail.musica_id);


#--8 : Inserir dados na tabela artista executando o query que seleciona o primeiro artista e o respetivo numero
drop procedure if exists InserirartistaPosicao;
@delimiter %%%;
CREATE PROCEDURE InserirartistaPosicao()
    NOT DETERMINISTIC
    READS SQL DATA
BEGIN
        declare x INT default 0;
        SET x = 1;
        WHILE x <= 28 DO
        INSERT INTO artista(nome_artistico,id)
        select TRIM(substring_index(substring_index(artists,',',@numero_virgulas),',',-1)) as artists,artista_id + x as artista_id
        from load_song_artists, (select @numero_virgulas := x) as init
        where LENGTH(artists) - LENGTH(REPLACE(artists, ',', '')) >= (@numero_virgulas-1);
        SET x = x + 1;
        end while;
END;
%%%
@delimiter ; 
%%%
call InserirartistaPosicao();

#-- 9 : Inserir dados nas restantes tabelas excepto contribuição artista.
#--Inserido 20 tipos de rotulos
INSERT INTO rotulo(id,descricao)
VALUES
('1','POP'),
('2','ROCK'),
('3','RAP'),
('4','DJ'),
('5','JAZZ'),
('6','KIZOMBA'),
('7','NEW AGE'),
('8','TOMORROW REMIX'),
('9','INFANTIL'),
('10','CLASSIC'),
('11','INSTRUMENTAL'),
('12','FUNK'),
('13','ELETRONICA'),
('14','COUNTRY'),
('15','FADO'),
('16','METAL'),
('17','REAGEATON'),
('18','SERTANEJO'),
('19','TRAP'),
('20','TRANSC');

#--Inserido 5 Albuns
INSERT INTO album(id,nome,data_lancamento)
VALUES
('10','Justin Bieber CHRTIMAS' , 2021),
('20','Survival ROCK HIT' ,1990),
('30','50 CENT Revive', 2020),
('40','2019 Remixed',2019),
('50','Kind of Blue',2002);
#--Inserido 5 faixas a cada Album
INSERT INTO faixa(musica_id,album_id,posicao)
VALUES
('017PF4Q3l4DBUiWoXk4OWT','10',1),
('003vvx7Niy0yvhvHt4a68B','10',2),
('0247StOpd3AkeBQzANX4Zf','10',3),
('01TnVDiet1DFTsyWKUKovl','10',4),
('00Mb3DuaIH1kjrwOku9CGU','10',5),
('01FvQEvHETjWqcDpQDJdTb','20',1),
('02FaKXXL7KUtRc7K0k54tL','20',2),
('00i2HU7TEzzftShjRrDSEF','20',3),
('00cBcYOlnHoXX9ver3cmdE','20',4),
('013AWvizllIUEC2FOBzOnh','20',5),
('01z2fBGB8Hl3Jd3zXe4IXR','30',1),
('01TyFEZu6mHbffsVfxgrFn','30',2),
('00GOPLxW4PGQuUYdPJh8K1','30',3),
('01ksPzu3Bw8Lsf9o6xIk8C','30',4),
('009ImBOrIUlWgla8U05RAC','30',5),
('00ko9WaS4jOX1kEk3gvHjf','40',1),
('00NAQYOP4AmWR549nnYJZu','40',2),
('01jIO8SJFnpSiNLH1JaBZ5','40',3),
('01JMnRUs2YOK6DDpdQASGY','40',4),
('01JPQ87UHeGysPVwTqMJHK','40',5),
('005lwxGU1tms6HGELIcUv9','50',1),
('00i0O74dXdaKKdCrqHnfXm','50',2),
('00qOE7OjRl0BpYiCiweZB2','50',3),
('00Ro1lnV3V6i87aY4t8Q43','50',4),
('01TuObJVd7owWchVRuQbQw','50',5);
#--Adicionei duas musicas que tem dois tipos de relacinamento
INSERT INTO musica_relacionada(musica_id1,musica_id2,descricao)
VALUES
('003d3VbyJTZiiOYT2W7fnQ','06uiDyZsrwnZ0o0q1Y8Ax2','Versao NOVA de 2008'),
('5sN6wOIayxsoY6BazbVPPo','7ouKT7R4BgwvAtoyzR8gCc','Adicionaram um novo participante');
#--Adicionar os tipos de contribuicao
INSERT INTO tipo_contribuicao(id,descricao)
VALUES
('1000','interprete'),
('2000','compositor da letra'),
('3000','compositor da música,'),
('4000','orquestrador'),
('5000','ilustrador'),
('6000',' produtor'),
('7000','outro tipo participacao');

#-- 10 :
#--Procurar pelos artistas duplicados
SELECT artista.nome_artistico,COUNT(nome_artistico)
FROM artista
GROUP BY nome_artistico
HAVING COUNT(nome_artistico) > 1;

#--Criar um indice para apagarosnomesArtisticos repetidos
CREATE INDEX index_nomeArtistico ON artista(nome_artistico);

#--Apagar os artistas duplicados
DELETE t1
FROM artista t1
JOIN artista t2 ON t1.id > t2.id AND t1.nome_artistico = t2.nome_artistico;

#-- 11 : Permita detectar se todos os valores de musica_id em load_song_artists existem na tabela musica. Os que não existirem devem ser eliminados;
SELECT * from load_song_artists where
load_song_artists.musica_id NOT IN(select musica.id from musica);
#-- Podemos verificar que deu 0 , uma vez que adientei esse processo nas linhas 154 a 157

#-- 12: Desenvolva um query que junta as tabelas “load_song_artists” e “artista” usando o nome do artista como critério de junção
select * 
from artista
INNER JOIN load_song_artists ON (LOCATE(artista.nome_artistico,artists) AND artista.id < load_song_artists.artista_id + 100 AND artista.id > load_song_artists.artista_id);

#--13 : Insira dados em contribuição de artista usando o query anterior
drop procedure if exists query13;
@delimiter %%%;
CREATE PROCEDURE query13()
    NOT DETERMINISTIC
    READS SQL DATA
BEGIN
        declare x INT default 0;
        SET x = 1;
        WHILE x <= 28 DO
        INSERT INTO contribuicao_artista(artista_id,musica_id,tipo_contribuicao_id)
        select artista.id,musica_id,'1000'
        from load_song_artists
        INNER JOIN artista ON(substring_index(substring_index(artists,',',@numero_virgulas),',',-1) = artista.nome_artistico),
        (select @numero_virgulas := x) as init
        where LENGTH(artists) - LENGTH(REPLACE(artists, ',', '')) >= (@numero_virgulas-1);
        SET x = x + 1;
        end while;
END;
%%%
@delimiter ; 
%%%
call query13();

#--14.1: contar o número de canções editadas nesse ano;
SET @year = 2020;
SELECT COUNT(musica.id) as ' número de canções editadas nesse ano'
FROM musica
WHERE musica.ano = @year;

#--14.2 : contar o número de musicas editadas por cada ano
drop procedure if exists contagemMusicasporAno;
@delimiter %%%;
CREATE PROCEDURE contagemMusicasporAno()
    NOT DETERMINISTIC
    READS SQL DATA
BEGIN
        declare x INT default 0;
        declare y INT default 0;
        SET x = 1920;
        WHILE x <= 2022 DO
        SELECT COUNT(musica.id)
        FROM musica
        WHERE musica.ano = x;
        SET x = x + 1;
        end while;
END;
%%%
@delimiter ; 
%%%
call contagemMusicasporAno();

#--14.3 : contar o número de musicas com o mesmo titulo
SELECT COUNT(titulos.repetidos) as 'Numero de musicas com o mesmo titulo'
FROM(
SELECT titulo,COUNT(*) as repetidos
FROM musica
GROUP BY titulo
HAVING COUNT(titulo) > 1
)AS titulos;

#--14.4 : Adicionar uma coluna na tabela musica para guardar a duração em Minuto:segundo
ALTER TABLE musica
ADD duracao_MS TIME;

UPDATE musica
SET duracao_MS = SEC_TO_TIME(musica.duracao/1000);

SELECT id, duracao,duracao_MS FROM musica;

#--14.5 : Associar 20 rótulos a pelo menos 10 artistas diferentes
INSERT INTO rotulo_artista(artista_id,rotulo_id)
VALUES
(101,'1'),
(101,'2'),
(201,'3'),
(201,'4'),
(202,'5'),
(202,'6'),
(301,'7'),
(301,'8'),
(401,'9'),
(401,'10'),
(501,'11'),
(501,'12'),
(502,'13'),
(502,'14'),
(601,'15'),
(601,'16'),
(602,'17'),
(602,'18'),
(701,'19'),
(701,'20');

INSERT INTO rotulo_musica(musica_id,rotulo_id)
VALUES
('017PF4Q3l4DBUiWoXk4OWT','1'),
('00ko9WaS4jOX1kEk3gvHjf','6');

#-- pesquisa que mostre as associações que foram feitas, indicando o nome do artista e os rótulos que lhe foram associados,
SELECT artista.id, artista.nome_artistico,GROUP_CONCAT(rotulo_artista.rotulo_id
ORDER BY rotulo_artista.rotulo_id ASC) as 'Rotulos Ligados Ordenados'
FROM artista
INNER JOIN rotulo_artista ON(rotulo_artista.artista_id = artista.id)
GROUP BY artista.id;

#--14.6 : um query que conte o número de vezes que cada rótulo é usado, mostrando o resultado por ordem decrescente
SELECT rotulo.id,COUNT(rotulo_artista.rotulo_id) as'Rotulos em Artistas',COUNT(rotulo_musica.rotulo_id) as 'Rotulos em Musicas' , COUNT(rotulo_musica.rotulo_id) + COUNT(rotulo_artista.rotulo_id) as 'Numero Vezes Rotulo Usado'
FROM rotulo
INNER JOIN rotulo_artista ON(rotulo.id = rotulo_artista.rotulo_id)
LEFT JOIN rotulo_musica ON(rotulo.id = rotulo_musica.rotulo_id)
GROUP BY rotulo.id
ORDER BY COUNT(rotulo_musica.rotulo_id) + COUNT(rotulo_artista.rotulo_id) DESC;

#--14.7 : .Dado um inteiro N, e os anos X e Y, escrever um query que retorna as N músicas mais dançáveis entre os anos X e Y (inclusive);
SET @x = 1990;
SET @y = 2000;
SELECT *
FROM musica
WHERE musica.ano >= @x AND musica.ano <= @y
ORDER BY musica.ano DESC LIMIT 20;

#--14.8 : todos os artistas que num dado período apenas lançaram uma música, ordenados alfabeticamente pelo nome do artista
SELECT artista.id, artista.nome_artistico as 'Nome do Artista'
FROM artista
INNER JOIN contribuicao_artista ON (artista.id = contribuicao_artista.artista_id)
INNER JOIN musica ON (musica.id = contribuicao_artista.musica_id)
WHERE musica.ano >= 2021 AND musica.ano <= 2022
GROUP BY artista.id, artista.nome_artistico
HAVING COUNT(*) = 1
ORDER by artista.nome_artistico ASC;

#--14.9 : tornar uma lista com os N artistas que mais temas musicais têm, considerando apenas aqueles que têm entre A e B temas
SET @A = 2019;
SET @B = 2020;
SELECT artista.id, artista.nome_artistico as 'Nome do Artista',COUNT(*) as 'NUMERO DE TEMAS MUSICAS ENTRE A E B'
FROM artista
INNER JOIN contribuicao_artista ON (artista.id = contribuicao_artista.artista_id)
INNER JOIN musica ON (musica.id = contribuicao_artista.musica_id)
WHERE musica.ano >= @A AND musica.ano <= @B
GROUP BY artista.id, artista.nome_artistico
HAVING COUNT(*) >= 1
ORDER BY COUNT(*) DESC LIMIT 10;

#--14.10 : Devolver os nomes dos rótulos que existam na base de dados associadas a Artistas que tenham pelo menos uma música entre os anos A e B
SET @A = 2000;
SET @B = 2020;
SELECT rotulo_artista.rotulo_id,rotulo.descricao as 'TIPO de Rotulo',artista.nome_artistico, count(*) as 'Musicas entre A e B'
FROM artista
INNER JOIN contribuicao_artista ON (artista.id = contribuicao_artista.artista_id)
INNER JOIN musica ON (musica.id = contribuicao_artista.musica_id)
INNER JOIN rotulo_artista ON (artista.id = rotulo_artista.artista_id)
INNER JOIN rotulo ON (rotulo_artista.rotulo_id = rotulo.id)
WHERE musica.ano >= @A AND musica.ano <= @B
GROUP BY artista.id, artista.nome_artistico,rotulo_artista.rotulo_id
HAVING COUNT(*) > 0
ORDER BY COUNT(*) DESC;

#--14.11 incompleta falta calcular a media da popularidade de cada artista
SET @A = 2000;
SET @B = 2010;
SELECT artista.id,artista.nome_artistico as 'Nome do Artista', musica.ano
FROM artista
INNER JOIN contribuicao_artista ON (artista.id = contribuicao_artista.artista_id)
INNER JOIN musica ON (musica.id = contribuicao_artista.musica_id)
WHERE musica.ano >= @A AND musica.ano <= @B
GROUP BY artista.id, artista.nome_artistico,musica.ano
HAVING COUNT(*) > 0
ORDER BY artista.nome_artistico ASC,musica.ano ASC;
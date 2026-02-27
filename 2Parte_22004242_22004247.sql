USE DEISIROCKSTAR;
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
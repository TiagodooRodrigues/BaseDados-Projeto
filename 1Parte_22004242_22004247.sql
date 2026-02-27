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
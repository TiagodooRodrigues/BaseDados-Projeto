USE DEISIROCKSTAR;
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
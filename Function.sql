USE Traduccion;
GO


IF OBJECT_ID('dbo.fTraducirFrase', 'TF') IS NOT NULL
    DROP FUNCTION dbo.fTraducirFrase;
GO


CREATE FUNCTION dbo.fTraducirFrase
(
    @Texto NVARCHAR(255),
    @IdiomaDestino VARCHAR(50)
)
RETURNS @TraduccionFinal TABLE
(
    Palabra NVARCHAR(255),
    Traduccion NVARCHAR(255)
)
AS
BEGIN
    DECLARE @IdIdioma INT;
    SELECT @IdIdioma = Id FROM Idioma WHERE Idioma = @IdiomaDestino;

   
    IF @IdIdioma IS NULL
        RETURN;

    
    DECLARE @TextoNormalizado NVARCHAR(255) =
        LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@Texto, 'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'));

    DECLARE @IdFraseCompleta INT;
    SELECT TOP 1 @IdFraseCompleta = Id
    FROM Frase
    WHERE LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(Texto, 'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u')) = @TextoNormalizado;

    IF @IdFraseCompleta IS NOT NULL
    BEGIN
        INSERT INTO @TraduccionFinal (Palabra, Traduccion)
        SELECT DISTINCT 
            F.Texto AS Palabra,
            ISNULL(T.Texto, '[sin traducción]') AS Traduccion
        FROM Frase F
        LEFT JOIN Traduccion T ON T.IdFrase = F.Id AND T.IdIdioma = @IdIdioma
        WHERE F.Id = @IdFraseCompleta;

        RETURN;
    END;

 
  
    DECLARE @xml XML = CAST('<w>' + REPLACE(@Texto, ' ', '</w><w>') + '</w>' AS XML);

    INSERT INTO @TraduccionFinal (Palabra, Traduccion)
    SELECT DISTINCT
        LTRIM(RTRIM(T.c.value('.', 'NVARCHAR(255)'))) AS Palabra,
        ISNULL(Td.Texto, '[sin traducción]') AS Traduccion
    FROM @xml.nodes('/w') AS T(c)
    OUTER APPLY (
        SELECT TOP 1 F.Id
        FROM Frase F
        WHERE LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(F.Texto, 'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'))
              = LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(T.c.value('.', 'NVARCHAR(255)'), 'á','a'),'é','e'),'í','i'),'ó','o'),'ú','u'))
    ) AS Fx(Id)
    LEFT JOIN Traduccion Td ON Td.IdFrase = Fx.Id AND Td.IdIdioma = @IdIdioma;

    RETURN;
END;
GO




SELECT * FROM dbo.fTraducirFrase(N'Buenos días', 'Alemán');


SELECT * FROM dbo.fTraducirFrase(N'BUENOS DIAS', 'Alemán');


SELECT * FROM dbo.fTraducirFrase(N'Hola Mundo', 'Inglés');


SELECT * FROM dbo.fTraducirFrase(N'Buenas noches amigos', 'Francés');
GO

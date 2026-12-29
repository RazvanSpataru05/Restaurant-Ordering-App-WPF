SET NOCOUNT ON;

IF DB_ID(N'RestaurantDB') IS NOT NULL
BEGIN
	RAISERROR(N'RestaurantDB already exists. Nothing was changed.', 16, 1);
	SET NOEXEC ON;
END
GO

CREATE DATABASE RestaurantDB;
GO

USE RestaurantDB;
GO

CREATE TABLE Categories
(
	CategoryId INT IDENTITY(1, 1) PRIMARY KEY,
	Name VARCHAR(100) NOT NULL
);

CREATE TABLE Allergens
(
	AllergenId INT IDENTITY(1, 1) PRIMARY KEY,
	Name NVARCHAR(200) NOT NULL
);

CREATE TABLE Products
(
	ProductId INT IDENTITY(1, 1) PRIMARY KEY,
	Name NVARCHAR(100) NOT NULL,
	Price DECIMAL(10, 2) NOT NULL,
	PortionQuantity NVARCHAR(100) NOT NULL,
	TotalQuantity DECIMAL(10, 3) NOT NULL,
	CategoryId INT NOT NULL REFERENCES Categories(CategoryId),
	IsAvailable BIT NOT NULL,
	ImagePath NVARCHAR(500) NOT NULL,
	Description NVARCHAR(MAX) NULL
);

CREATE TABLE ProductAllergens
(
	ProductId INT NOT NULL REFERENCES Products(ProductId),
	AllergenId INT NOT NULL REFERENCES Allergens(AllergenId),
	CONSTRAINT PK_ProductAllergens PRIMARY KEY (ProductId, AllergenId)
);

CREATE TABLE Menus
(
	MenuId INT IDENTITY(1, 1) PRIMARY KEY,
	Name NVARCHAR(100) NOT NULL,
	CategoryId INT NOT NULL REFERENCES Categories(CategoryId),
	DiscountPercent DECIMAL(5, 2) NOT NULL,
	ImagePath NVARCHAR(500) NULL,
	Description NVARCHAR(500) NULL
);

CREATE TABLE MenuProducts
(
	MenuId INT NOT NULL REFERENCES Menus(MenuId),
	ProductId INT NOT NULL REFERENCES Products(ProductId),
	PortionQuantity NVARCHAR(50) NOT NULL,
	CONSTRAINT PK_MenuProducts PRIMARY KEY (MenuId, ProductId)
);

CREATE TABLE Users
(
	UserId INT IDENTITY(1, 1) PRIMARY KEY,
	FirstName NVARCHAR(100) NOT NULL,
	LastName NVARCHAR(100) NOT NULL,
	Email NVARCHAR(255) NOT NULL UNIQUE,
	Phone NVARCHAR(100) NOT NULL UNIQUE,
	DeliveryAddress NVARCHAR(255) NOT NULL,
	PasswordHash NVARCHAR(500) NOT NULL,
	Role NVARCHAR(50) NOT NULL
);

CREATE TABLE Orders
(
	OrderId INT IDENTITY(1, 1) PRIMARY KEY,
	UserId INT NOT NULL REFERENCES Users(UserId),
	OrderCode NVARCHAR(50) NOT NULL UNIQUE,
	OrderDate DATETIME NOT NULL,
	EstimatedDeliveryTime DATETIME NOT NULL,
	TotalPrice DECIMAL(10, 2) NOT NULL,
	DeliveryCost DECIMAL(10, 2) NULL,
	Status NCHAR(50) NOT NULL
);

CREATE TABLE OrderItems
(
	OrderItemId INT IDENTITY(1, 1) PRIMARY KEY,
	OrderId INT NOT NULL REFERENCES Orders(OrderId),
	ProductId INT NULL REFERENCES Products(ProductId),
	MenuId INT NULL REFERENCES Menus(MenuId),
	Quantity INT NOT NULL,
	UnitPrice DECIMAL(10, 2) NOT NULL
);
GO

CREATE PROCEDURE sp_AddMenuProduct
	@MenuId INT,
	@ProductId INT,
	@PortionQuantity NVARCHAR(50)
AS
BEGIN
	INSERT INTO MenuProducts(MenuId, ProductId, PortionQuantity)
	VALUES (@MenuId, @ProductId, @PortionQuantity)
END
GO

CREATE PROCEDURE sp_AddOrderItem
	@OrderId INT,
	@ProductId INT = NULL,
	@MenuId INT = NULL,
	@Quantity INT,
	@UnitPrice DECIMAL(10, 2)

AS
BEGIN
	INSERT INTO OrderItems(OrderId, ProductId, MenuId, Quantity, UnitPrice)
	VALUES (@OrderId, @ProductId, @MenuId, @Quantity, @UnitPrice)
END
GO

CREATE PROCEDURE sp_AddProduct
	@Name NVARCHAR(255),
	@CategoryId INT,
	@PortionQuantity NVARCHAR(50),
	@TotalQuantity DECIMAL(10,2),
	@Price DECIMAL(10,2),
	@ImagePath NVARCHAR(255),
	@Description NVARCHAR(MAX) = NULL
AS
BEGIN
	IF EXISTS (SELECT 1 FROM Products WHERE Name = @Name)
		RETURN;

	INSERT INTO Products (Name, CategoryId, PortionQuantity, TotalQuantity, Price, ImagePath, IsAvailable, Description)
	VALUES (@Name, @CategoryId, @PortionQuantity, @TotalQuantity, @Price, @ImagePath, 1, @Description)
END
GO

CREATE PROCEDURE sp_AuthenticateUser
	@Email NVARCHAR(255),
	@PasswordHash NVARCHAR(500)
AS
BEGIN
	SELECT UserId, FirstName, LastName, Email, Phone, DeliveryAddress, Role
	FROM Users
	WHERE Email = @Email AND PasswordHash = @PasswordHash
END
GO

CREATE PROCEDURE sp_ClearMenuProducts
	@MenuId INT

AS
BEGIN
	DELETE FROM MenuProducts WHERE MenuId = @MenuId
END
GO

CREATE PROCEDURE sp_CreateOrder
	@UserId INT,
	@EstimatedDeliveryTime DATETIME,
	@TotalPrice DECIMAL(10, 2),
	@DeliveryCost DECIMAL(10, 2),

	@OrderId INT OUTPUT,
	@OrderCode NVARCHAR(50) OUTPUT
AS
BEGIN
	DECLARE @GeneratedCode NVARCHAR(50) = NEWID()
	INSERT INTO Orders(UserId, OrderCode, OrderDate, EstimatedDeliveryTime, TotalPrice, DeliveryCost, Status)
	VALUES (@UserId, @GeneratedCode, GETDATE(), @EstimatedDeliveryTime, @TotalPrice, @DeliveryCost, 'Recorded')
	SET @OrderId = SCOPE_IDENTITY()
	SET @OrderCode = @GeneratedCode
END
GO

CREATE PROCEDURE sp_GetAllAllergens

AS
BEGIN
	SELECT AllergenId, Name FROM Allergens
END
GO

CREATE PROCEDURE sp_GetAllCategories

AS
BEGIN
	SELECT CategoryId, Name
	FROM Categories
END
GO

CREATE PROCEDURE sp_GetAllMenuItems
AS
BEGIN
	SET NOCOUNT ON;

	SELECT
		mp.MenuId,
		p.Name AS ProductName,
		mp.PortionQuantity
	FROM dbo.MenuProducts AS mp
	INNER JOIN dbo.Products AS p
		ON p.ProductId = mp.ProductId
	ORDER BY mp.MenuId;
END
GO

CREATE PROCEDURE sp_GetAllMenus
AS
BEGIN
	SELECT m.MenuId, m.Name, m.CategoryId, m.DiscountPercent, m.ImagePath,
		   ISNULL(SUM(p.Price), 0) AS CalculatedPrice
	FROM Menus m
	LEFT JOIN MenuProducts mp ON mp.MenuId = m.MenuId
	LEFT JOIN Products p ON p.ProductId = mp.ProductId
	GROUP BY m.MenuId, m.Name, m.CategoryId, m.DiscountPercent, m.ImagePath
END
GO

CREATE PROCEDURE sp_GetAllOrders
AS
BEGIN
	SELECT o.OrderId, o.OrderCode, o.OrderDate, o.EstimatedDeliveryTime,
		   o.TotalPrice, o.DeliveryCost, o.Status,
		   u.FirstName, u.LastName, u.Phone, u.DeliveryAddress
	FROM Orders o
	INNER JOIN Users u ON o.UserId = u.UserId
	ORDER BY o.OrderDate DESC
END
GO

CREATE PROCEDURE sp_GetAllProductAllergens
AS
BEGIN
	SELECT pa.ProductId, a.AllergenId, a.Name
	FROM Allergens a
	INNER JOIN ProductAllergens pa ON pa.AllergenId = a.AllergenId
END
GO

CREATE PROCEDURE sp_GetAllProducts
AS
BEGIN
	SELECT p.ProductId, p.Name, p.Price, p.PortionQuantity, p.TotalQuantity,
	p.CategoryId, p.IsAvailable, p.ImagePath, p.Description, c.Name AS CategoryName
	FROM Products AS p
	INNER JOIN Categories AS c ON p.CategoryId = c.CategoryId
END
GO

CREATE PROCEDURE sp_GetLowStockProducts
	@LowQuantity DECIMAL(10, 3)
AS
BEGIN
	SELECT ProductId, Name, Price, PortionQuantity, TotalQuantity
	FROM Products
	WHERE TotalQuantity < @LowQuantity
END
GO

CREATE PROCEDURE sp_GetMenuProducts
	@MenuId INT
AS
BEGIN
	SELECT mp.MenuId, mp.ProductId, mp.PortionQuantity, p.TotalQuantity, p.Price
	FROM Products p
	INNER JOIN MenuProducts mp
	ON mp.ProductId = p.ProductId
	WHERE mp.MenuId = @MenuId
END
GO

CREATE PROCEDURE sp_GetOrderItems
		@OrderId INT
AS
BEGIN
	SELECT oi.Quantity, oi.UnitPrice, oi.ProductId, oi.MenuId,
			p.Name AS ProductName, m.Name AS MenuName
	FROM OrderItems oi
	LEFT JOIN Products p ON p.ProductId = oi.ProductId
	LEFT JOIN Menus m ON m.MenuId = oi.MenuId
	WHERE oi.OrderId = @OrderId
END
GO

CREATE PROCEDURE sp_GetOrdersByUser
	@UserId INT
AS
BEGIN
	SELECT u.FirstName AS FirstName, u.LastName AS LastName,
	o.OrderId ,o.OrderCode, o.OrderDate, o.EstimatedDeliveryTime, o.TotalPrice,
	o.DeliveryCost, o.Status FROM Orders AS o
	INNER JOIN Users as u ON o.UserId = u.UserId
	WHERE o.UserId = @UserId
	ORDER BY o.OrderDate DESC
END
GO

CREATE PROCEDURE sp_GetProductAllergens
	@ProductId INT

AS
BEGIN
	SELECT a.AllergenId, a.Name
	FROM Allergens AS a
	INNER JOIN ProductAllergens AS pa
	ON pa.AllergenId = a.AllergenId
	WHERE pa.ProductId = @ProductId
END
GO

CREATE PROCEDURE sp_GetProductsByCategory
	@CategoryId INT
AS
BEGIN
	SELECT p.ProductId, p.Name, p.Price, p.PortionQuantity, p.TotalQuantity,
	p.CategoryId, p.IsAvailable, c.Name AS CategoryName
	FROM Products AS p
	INNER JOIN Categories AS c ON p.CategoryId = c.CategoryId
	WHERE p.CategoryId = @CategoryId
END
GO

CREATE PROCEDURE sp_RegisterUser
	@FirstName NVARCHAR(100),
	@LastName NVARCHAR(100),
	@Email NVARCHAR(255),
	@Phone NVARCHAR(100),
	@DeliveryAddress NVARCHAR(255),
	@PasswordHash NVARCHAR(500)
AS
BEGIN
	INSERT INTO Users (FirstName, LastName, Email, Phone, DeliveryAddress, PasswordHash, Role)
	VALUES (@FirstName, @LastName, @Email, @Phone, @DeliveryAddress, @PasswordHash, 'Client')
END
GO

CREATE PROCEDURE sp_UpdateOrderStatus
	@OrderId INT,
	@Status NVARCHAR(50)
AS
BEGIN
	IF EXISTS (SELECT 1 FROM Orders WHERE OrderId = @OrderId)
	BEGIN
		UPDATE Orders
		Set Status = @Status
		WHERE OrderId = @OrderId
	END
END
GO

CREATE PROCEDURE sp_UpdateProduct
	@ProductId INT,
	@Name NVARCHAR(100),
	@Price DECIMAL(10, 2),
	@PortionQuantity NVARCHAR(100),
	@TotalQuantity DECIMAL(10, 3),
	@CategoryId INT
AS
BEGIN
	IF EXISTS (SELECT 1 FROM Products WHERE ProductId = @ProductId)
	BEGIN
		UPDATE Products
		SET Name = @Name,
			Price = @Price,
			PortionQuantity = @PortionQuantity,
			TotalQuantity = @TotalQuantity,
			CategoryId = @CategoryId
		WHERE ProductId = @ProductId
	END
END
GO

CREATE PROCEDURE sp_UpdateProductQuantity
	@ProductId INT,
	@TotalQuantity DECIMAL(10, 3)
AS
BEGIN
	IF EXISTS (SELECT 1 FROM Products WHERE ProductId = @ProductId)
	BEGIN
		UPDATE Products
		SET TotalQuantity = @TotalQuantity
		WHERE ProductId = @ProductId
	END
END
GO

SET IDENTITY_INSERT Categories ON;
INSERT INTO Categories (CategoryId, Name) VALUES
	(1, N'Antipasti'),
	(2, N'Primi Piatti'),
	(3, N'Secondi Piatti'),
	(4, N'Contorni'),
	(5, N'Dolci'),
	(6, N'Bevande');
SET IDENTITY_INSERT Categories OFF;

SET IDENTITY_INSERT Allergens ON;
INSERT INTO Allergens (AllergenId, Name) VALUES
	(1, N'Gluten'),
	(2, N'Eggs'),
	(3, N'Dairy'),
	(4, N'Fish'),
	(5, N'Shellfish'),
	(6, N'Peanuts'),
	(7, N'Tree Nuts'),
	(8, N'Soy');
SET IDENTITY_INSERT Allergens OFF;

SET IDENTITY_INSERT Products ON;
INSERT INTO Products (ProductId, Name, Price, PortionQuantity, TotalQuantity, CategoryId, IsAvailable, ImagePath, Description) VALUES
	(2, N'Bruschetta al Pomodoro (Tomato Bruschetta)', 18.00, N'150g', 50.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/tomato_bruschetta.png', N'Crispy toasted bread topped with fresh tomatoes, garlic, basil, and olive oil. A light and classic Italian appetizer full of Mediterranean flavor.'),
	(3, N'Carpaccio di Manzo (Beef Carpaccio)', 32.00, N'120g', 2760.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/beef_carpaccio.png', N'Thinly sliced raw beef served with parmesan, arugula, and olive oil. Elegant, delicate, and rich in flavor.'),
	(4, N'Caprese (Mozzarella & Tomato Salad)', 24.00, N'200g', 300.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/mozzarella_tomato_salad.png', N'Fresh mozzarella paired with ripe tomatoes and basil leaves. Finished with olive oil for a refreshing Italian salad.'),
	(5, N'Spaghetti alla Carbonara (Carbonara Pasta)', 38.00, N'350g', 4500.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/carbonara_pasta.png', N'Traditional Roman pasta made with pancetta, egg yolk, parmesan cheese, and black pepper. Creamy and comforting without added cream.'),
	(6, N'Penne all''Arrabbiata (Spicy Tomato Pasta)', 34.00, N'350g', 5000.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/spicy_tomato_salad.png', N'Penne pasta tossed in a spicy tomato and garlic sauce. Simple, bold, and full of heat.'),
	(7, N'Risotto ai Funghi (Mushroom Risotto)', 42.00, N'300g', 3640.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/mushroom_risotto.png', N'Creamy Arborio rice cooked with mushrooms, parmesan, and herbs. Rich texture with earthy flavors.'),
	(8, N'Pollo alla Parmigiana (Parmesan Chicken)', 52.00, N'300g', 1300.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/parmesan_chicken.png', N'Breaded chicken breast baked with tomato sauce and melted parmesan cheese. Served hot with classic Italian flavors.'),
	(10, N'Branzino al Forno (Baked Sea Bass)', 68.00, N'350g', 2650.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/baked_sea_bass.png', N'Oven-baked sea bass seasoned with herbs, lemon, and olive oil. Light, fresh, and perfectly balanced.'),
	(11, N'Bistecca alla Fiorentina (Florentine Steak)', 95.00, N'400g', 3100.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/florentine_steak.png', N'Traditional Tuscan-style grilled steak cooked to perfection. Juicy, tender, and full of smoky flavor.'),
	(12, N'Patate al Rosmarino (Rosemary Potatoes)', 16.00, N'200g', 3560.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/rosemary_potatoes.png', N'Roasted potatoes flavored with rosemary and olive oil. Crispy on the outside and soft inside.'),
	(13, N'Verdure Grigliate (Grilled Vegetables)', 18.00, N'200g', 2800.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/grilled_vegetables.png', N'Seasonal vegetables grilled with herbs and olive oil. Healthy, colorful, and flavorful.'),
	(14, N'Insalata Mista (Mixed Salad)', 14.00, N'150g', 2350.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/mixed_salad.png', N'Fresh mixed greens with tomatoes, cucumbers, and light dressing. A refreshing side dish for any meal.'),
	(15, N'Tiramisù (Coffee Mascarpone Dessert)', 28.00, N'180g', 2640.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/tiramisu.png', N'Classic Italian dessert layered with mascarpone cream, coffee-soaked biscuits, and cocoa powder. Smooth and indulgent.'),
	(16, N'Panna Cotta (Vanilla Cream Dessert)', 24.00, N'160g', 2500.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/panna_cotta.png', N'Silky vanilla cream dessert served chilled with sweet topping. Light, creamy, and elegant.'),
	(17, N'Cannoli Siciliani (Sicilian Cream Pastry)', 22.00, N'150g', 1550.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/sicilian_cream_pastry.png', N'Crispy pastry tubes filled with sweet ricotta cream. A famous Sicilian dessert with rich texture.'),
	(18, N'Acqua Naturale (Still Water)', 8.00, N'500ml', 9500.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/acqua_naturale.png', N'Refreshing natural still water served chilled. Perfect alongside any meal.'),
	(19, N'Acqua Frizzante (Sparkling Water)', 10.00, N'500ml', 9000.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/acqua_frizzante.png', N'Sparkling mineral water with refreshing bubbles. A classic Italian table drink.'),
	(20, N'Vino Rosso della Casa (House Red Wine)', 22.00, N'200ml', 3700.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/house_red_wine.png', N'Smooth and balanced house red wine selected to pair with Italian dishes. Rich aromas and pleasant finish.'),
	(21, N'Caffè Espresso (Espresso Coffee)', 7.00, N'50ml', 0.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/espresso_coffee.png', N'Authentic Italian espresso with intense aroma and bold flavor. Served freshly brewed.'),
	(22, N'Lasagna al Forno (Baked Lasagna)', 35.00, N'150g', 2000.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/baked_lasagna.png', N'Layers of pasta, meat sauce, béchamel, and cheese baked until golden. A hearty Italian comfort dish.'),
	(23, N'Bruschetta al Tartufo (Truffle Bruschetta)', 26.00, N'150g', 1200.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/truffle_bruschetta.png', N'Toasted bread topped with creamy truffle spread and herbs. Rich aroma with luxurious flavor.'),
	(24, N'Focaccia con Rosmarino (Rosemary Focaccia)', 16.00, N'200g', 2500.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/rosemary_focaccia.png', N'Soft Italian flatbread baked with rosemary and olive oil. Perfect as a snack or side dish.'),
	(25, N'Antipasto Italiano (Italian Appetizer Platter)', 36.00, N'300g', 1800.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/italian_appetizer_edition.png', N'Selection of cured meats, cheeses, olives, and vegetables. Ideal for sharing before the main course.'),
	(26, N'Calamari Fritti (Fried Calamari)', 34.00, N'250g', 1400.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/fried_calamari.png', N'Crispy fried squid rings served with lemon and sauce. Lightly breaded and perfectly golden.'),
	(27, N'Mozzarella in Carrozza (Fried Mozzarella Sandwich)', 22.00, N'180g', 1700.000, 1, 1, N'/RestaurantOrderingApp;component/Assets/Images/fried_mozzarella_sandwich.png', N'Fried mozzarella sandwich with melted cheese center and crispy crust. A delicious Italian street-food classic.'),
	(28, N'Tagliatelle ai Frutti di Mare (Seafood Tagliatelle)', 48.00, N'400g', 1700.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/seafood_tagliatelle.png', N'Fresh tagliatelle pasta served with mixed seafood in a savory sauce. Rich maritime flavors in every bite.'),
	(29, N'Gnocchi al Pesto (Pesto Gnocchi)', 39.00, N'350g', 2050.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pesto_gnocchi.png', N'Soft potato dumplings coated in basil pesto sauce. Fragrant, creamy, and satisfying.'),
	(30, N'Fettuccine Alfredo', 41.00, N'380g', 1820.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/fettuccine_alfredo.png', N'Fresh fettuccine pasta tossed in creamy parmesan butter sauce. Smooth and comforting Italian classic.'),
	(31, N'Ravioli Ricotta e Spinaci (Ricotta & Spinach Ravioli)', 44.00, N'360g', 1900.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/ricotta_spinach_ravioli.png', N'Homemade ravioli filled with ricotta cheese and spinach. Served with delicate sauce for a balanced taste.'),
	(32, N'Linguine al Salmone (Salmon Linguine)', 52.00, N'400g', 1600.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/salmon_linguine.png', N'Linguine pasta combined with tender salmon in creamy sauce. Elegant seafood pasta with rich flavor.'),
	(33, N'Pizza Margherita', 32.00, N'500g', 2950.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pizza_margherita.png', N'Traditional pizza with tomato sauce, mozzarella, and fresh basil. Simple ingredients with authentic Italian taste.'),
	(34, N'Pizza Quattro Formaggi', 39.00, N'550g', 1900.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pizza_quattro_formaggi.png', N'Pizza topped with a blend of four melted cheeses. Rich, creamy, and full of flavor.'),
	(35, N'Pizza Diavola', 42.00, N'550g', 1800.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pizza_diavola.png', N'Spicy salami pizza with tomato sauce and mozzarella cheese. Bold and slightly fiery.'),
	(36, N'Pizza Prosciutto e Funghi', 40.00, N'550g', 1300.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pizza_prosciutto_e_funghi.png', N'Classic pizza topped with ham and mushrooms. Savory and perfectly balanced.'),
	(37, N'Pizza Capricciosa', 45.00, N'600g', 2100.000, 2, 1, N'/RestaurantOrderingApp;component/Assets/Images/pizza_capricciosa.png', N'Italian pizza with ham, mushrooms, olives, and artichokes. Loaded with traditional Mediterranean ingredients.'),
	(38, N'Saltimbocca alla Romana', 58.00, N'320g', 1300.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/saltimbocca_alla_romana.png', N'Tender meat topped with prosciutto and sage in a delicate wine sauce. A refined Roman specialty.'),
	(39, N'Osso Buco alla Milanese', 78.00, N'450g', 900.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/osso_buco_alla_milanese.png', N'Slow-cooked veal shank served with rich sauce and herbs. Tender meat that falls off the bone.'),
	(40, N'Filetto di Salmone al Limone (Lemon Salmon Fillet)', 72.00, N'350g', 1100.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/lemon_salmon_fillet.png', N'Grilled salmon fillet finished with fresh lemon sauce. Light, healthy, and flavorful.'),
	(41, N'Cotoletta alla Milanese (Milanese Veal Cutlet)', 64.00, N'380g', 1000.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/milanese_veal_milanese.png', N'Breaded veal cutlet fried until golden and crispy. A famous Milanese classic.'),
	(42, N'Anatra all’Arancia (Duck with Orange Sauce)', 69.00, N'360g', 490.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/duck_with_orange_sauce.png', N'Roasted duck served with aromatic orange sauce. Sweet and savory flavors perfectly combined.'),
	(43, N'Lasagna Vegetariana (Vegetarian Lasagna)', 37.00, N'350g', 1800.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/vegetarian_lasagna.png', N'Baked lasagna layered with vegetables, tomato sauce, and cheese. A delicious meat-free alternative.'),
	(44, N'Pollo al Limone (Lemon Chicken)', 49.00, N'320g', 1400.000, 3, 1, N'/RestaurantOrderingApp;component/Assets/Images/lemon_chicken.png', N'Tender chicken cooked in a light lemon butter sauce. Fresh, savory, and comforting.'),
	(45, N'Purè di Patate (Mashed Potatoes)', 15.00, N'200g', 3000.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/mashed_potatoes.png', N'Creamy mashed potatoes prepared with butter and milk. Smooth and comforting side dish.'),
	(46, N'Riso alle Erbe (Herb Rice)', 17.00, N'200g', 2600.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/herb_rice.png', N'Fragrant rice seasoned with Italian herbs and olive oil. Simple and flavorful accompaniment.'),
	(47, N'Spinaci Saltati (Sauteed Spinach)', 19.00, N'180g', 1700.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/sauteed_spinach.png', N'Fresh spinach sautéed with garlic and olive oil. Light and nutritious side dish.'),
	(48, N'Funghi Trifolati (Sauteed Mushrooms)', 21.00, N'180g', 1600.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/sauteed_muhsrooms.png', N'Mushrooms sautéed with garlic, parsley, and olive oil. Rich earthy flavor with Italian herbs.'),
	(49, N'Insalata Caesar', 24.00, N'250g', 2000.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/insalata_caesar.png', N'Crisp romaine lettuce with parmesan, croutons, and Caesar dressing. A timeless and satisfying salad.'),
	(50, N'Insalata Rucola e Parmigiano (Rocket & Parmesan Salad)', 22.00, N'200g', 1600.000, 4, 1, N'/RestaurantOrderingApp;component/Assets/Images/insalata_rucola_e_parmigiano.png', N'Fresh arugula salad topped with parmesan shavings and olive oil. Peppery, fresh, and elegant.'),
	(51, N'Gelato Italiano (Italian Ice Cream)', 20.00, N'180g', 3200.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/italian_ice_cream.png', N'Authentic Italian-style ice cream with creamy texture and rich taste. Served in a variety of flavors.'),
	(52, N'Profiteroles al Cioccolato (Chocolate Profiteroles)', 27.00, N'220g', 1700.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/chocolate_profiteroles.png', N'Cream-filled pastry puffs covered in chocolate sauce. Sweet, airy, and indulgent.'),
	(53, N'Cheesecake ai Frutti di Bosco (Berry Cheesecake)', 29.00, N'200g', 1500.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/berry_cheesecake.png', N'Creamy cheesecake topped with mixed forest berries. Smooth texture with fruity freshness.'),
	(54, N'Torta al Cioccolato (Chocolate Cake)', 26.00, N'210g', 1600.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/chocolate_cake.png', N'Rich chocolate cake with moist texture and deep cocoa flavor. Perfect for chocolate lovers.'),
	(55, N'Affogato al Caffè (Espresso with Ice Cream)', 18.00, N'150ml', 2100.000, 5, 1, N'/RestaurantOrderingApp;component/Assets/Images/espresso_with_ice_cream.png', N'Vanilla ice cream topped with hot espresso coffee. A perfect mix of hot and cold flavors.'),
	(57, N'Suc d’Arancia Fresco (Fresh Orange Juice)', 16.00, N'350ml', 3800.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/fresh_orange_juice.png', N'Freshly squeezed orange juice full of natural flavor and vitamins. Served chilled.'),
	(58, N'Cappuccino Italiano', 12.00, N'250ml', 2900.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/cappuccino_italiano.png', N'Traditional cappuccino with espresso, steamed milk, and creamy foam. Smooth and aromatic coffee drink.'),
	(59, N'Latte Macchiato', 14.00, N'300ml', 2600.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/latte_machiatto.png', N'Layered milk coffee with smooth espresso and steamed milk. Mild, creamy, and elegant.'),
	(60, N'Chianti Classico Wine', 36.00, N'200ml', 1400.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/chianti_classico_wine.png', N'Classic Italian red wine with fruity aroma and balanced tannins. Perfect with meat and pasta dishes.'),
	(61, N'Prosecco Italiano', 30.00, N'200ml', 1800.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/prosecco_wine.png', N'Sparkling Italian wine with fresh and fruity notes. Ideal for celebrations or aperitivo.'),
	(62, N'Birra Moretti', 18.00, N'330ml', 3500.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/birra_moretti.png', N'Authentic Italian lager beer with smooth and refreshing taste. Perfectly chilled for any occasion.'),
	(63, N'Negroni Cocktail', 28.00, N'250ml', 1200.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/negroni_cocktail.png', N'Classic Italian cocktail made with gin, vermouth, and Campari. Bold, bitter, and sophisticated.'),
	(64, N'Aperol Spritz', 26.00, N'300ml', 1320.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/aperol_spritz.png', N'Refreshing Italian cocktail with Aperol, prosecco, and sparkling water. Light, bubbly, and slightly citrusy.'),
	(65, N'Campari Orange', 24.00, N'300ml', 1600.000, 6, 1, N'/RestaurantOrderingApp;component/Assets/Images/campari_orange.png', N'Campari mixed with fresh orange juice for a bittersweet cocktail. Refreshing and vibrant Italian aperitif.');
SET IDENTITY_INSERT Products OFF;

INSERT INTO ProductAllergens (ProductId, AllergenId) VALUES
	(2, 1),
	(3, 3),
	(4, 1),
	(4, 2),
	(4, 3),
	(5, 1),
	(5, 2),
	(5, 3),
	(6, 1),
	(7, 3),
	(8, 1),
	(8, 3),
	(10, 4),
	(12, 3),
	(13, 1),
	(13, 2),
	(13, 3),
	(15, 1),
	(15, 2),
	(15, 3),
	(16, 3),
	(17, 1),
	(17, 3),
	(22, 1),
	(22, 2),
	(22, 3),
	(23, 1),
	(23, 3),
	(24, 1),
	(25, 3),
	(26, 1),
	(26, 4),
	(26, 5),
	(27, 1),
	(27, 2),
	(27, 3),
	(28, 1),
	(28, 4),
	(28, 5),
	(29, 1),
	(29, 2),
	(29, 3),
	(29, 7),
	(30, 1),
	(30, 3),
	(31, 1),
	(31, 2),
	(31, 3),
	(32, 1),
	(32, 4),
	(33, 1),
	(33, 3),
	(34, 1),
	(34, 3),
	(35, 1),
	(35, 3),
	(36, 1),
	(36, 3),
	(37, 1),
	(37, 3),
	(38, 3),
	(39, 3),
	(40, 3),
	(40, 4),
	(41, 1),
	(41, 2),
	(42, 3),
	(43, 1),
	(43, 2),
	(43, 3),
	(44, 3),
	(49, 2),
	(49, 3),
	(49, 4),
	(50, 3),
	(51, 3),
	(52, 1),
	(52, 2),
	(52, 3),
	(53, 1),
	(53, 2),
	(53, 3),
	(54, 1),
	(54, 2),
	(54, 3),
	(55, 3),
	(58, 3),
	(59, 3);

SET IDENTITY_INSERT Menus ON;
INSERT INTO Menus (MenuId, Name, CategoryId, DiscountPercent, ImagePath, Description) VALUES
	(1, N'Serata Romana', 2, 10.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A refined Italian dining experience inspired by the flavors of Rome. Includes classic pasta, creamy risotto, and carefully selected wine.'),
	(2, N'Piatto del Mare', 3, 10.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A seafood-focused menu featuring fresh Mediterranean flavors and premium fish dishes. Perfect for lovers of elegant coastal cuisine.'),
	(3, N'Dolce Vita', 5, 10.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A delightful dessert menu created for those who enjoy authentic Italian sweets and coffee specialties. Smooth, creamy, and indulgent flavors in every bite.'),
	(4, N'Sapori Toscani', 2, 12.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'Traditional Tuscan-inspired dishes with rich meats, rustic sides, and fine Italian wine. A warm and authentic countryside dining experience.'),
	(5, N'Bella Napoli', 2, 15.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A vibrant menu dedicated to the famous flavors of Naples and southern Italy. Includes artisan pizzas and refreshing Italian cocktails.'),
	(6, N'Cena Italiana', 3, 18.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A complete Italian dinner experience combining hearty main courses with comforting desserts. Perfect for a satisfying evening meal.'),
	(7, N'Mediterraneo Deluxe', 3, 20.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'Premium Mediterranean dishes prepared with fresh ingredients and elegant presentation. A balanced menu with seafood, salads, and sparkling wine.'),
	(8, N'Pizza Festa', 2, 14.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A celebration of authentic Italian pizza with a selection of classic recipes and fresh toppings. Ideal for sharing with friends and family.'),
	(9, N'Pasta Passione', 2, 16.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A menu dedicated to handmade pasta and rich Italian sauces. Creamy textures and authentic flavors crafted for pasta lovers.'),
	(10, N'Famiglia Italiana', 3, 25.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'Generous portions and comforting Italian classics designed for sharing. A warm family-style menu with traditional recipes.'),
	(11, N'Gusto di Milano', 3, 17.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'Elegant northern Italian specialties inspired by the cuisine of Milan. Rich meats, refined sauces, and premium side dishes.'),
	(12, N'Dolci Italiani', 5, 10.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A sweet collection of Italy’s most beloved desserts and coffee treats. Perfect for ending any meal with authentic Italian flavor.'),
	(13, N'Aperitivo Italiano', 6, 12.00, N'/RestaurantOrderingApp;component/Assets/Images/default_product.png', N'A light and refreshing menu inspired by the Italian aperitivo tradition. Includes appetizers and signature cocktails ideal for social evenings.');
SET IDENTITY_INSERT Menus OFF;

INSERT INTO MenuProducts (MenuId, ProductId, PortionQuantity) VALUES
	(1, 5, N'250'),
	(1, 7, N'180'),
	(1, 12, N'120'),
	(1, 20, N'150'),
	(2, 13, N'100'),
	(2, 28, N'220'),
	(2, 40, N'180'),
	(2, 61, N'150'),
	(3, 15, N'100'),
	(3, 16, N'90'),
	(3, 53, N'90'),
	(3, 58, N'120'),
	(4, 23, N'80'),
	(4, 38, N'220'),
	(4, 45, N'120'),
	(4, 60, N'150'),
	(5, 33, N'250'),
	(5, 34, N'250'),
	(5, 35, N'250'),
	(5, 64, N'180'),
	(6, 12, N'100'),
	(6, 22, N'220'),
	(6, 44, N'180'),
	(6, 54, N'100'),
	(7, 28, N'180'),
	(7, 40, N'160'),
	(7, 50, N'100'),
	(7, 61, N'150'),
	(8, 33, N'500g'),
	(8, 34, N'550g'),
	(8, 35, N'550g'),
	(8, 36, N'550g'),
	(8, 37, N'600g'),
	(8, 62, N'330ml'),
	(9, 29, N'220'),
	(9, 30, N'220'),
	(9, 31, N'220'),
	(9, 58, N'120'),
	(10, 38, N'320g'),
	(10, 43, N'350g'),
	(10, 49, N'250g'),
	(10, 62, N'330ml'),
	(11, 41, N'220'),
	(11, 42, N'200'),
	(11, 48, N'100'),
	(11, 60, N'150'),
	(12, 51, N'90'),
	(12, 52, N'100'),
	(12, 53, N'90'),
	(12, 55, N'120'),
	(13, 2, N'80'),
	(13, 24, N'100'),
	(13, 63, N'180'),
	(13, 64, N'180');

INSERT INTO Users (FirstName, LastName, Email, Phone, DeliveryAddress, PasswordHash, Role) VALUES
	(N'Demo', N'Employee', N'employee@restaurant.test', N'0700000000', N'1 Restaurant Street, Brasov', CONVERT(NVARCHAR(500), HASHBYTES('SHA2_256', 'Employee!1'), 2), N'Employee');
GO

SET NOEXEC OFF;
GO

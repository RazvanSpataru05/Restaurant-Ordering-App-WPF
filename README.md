# Sapori d'Italia

A desktop ordering app for an Italian restaurant, written in C# with WPF and SQL Server. Clients browse the menu as an open book, filter it by allergens and place orders, while employees follow the orders and the stock from an admin panel.

## Preview

![Sapori d'Italia preview](media/sapori_ditalia_preview.gif)

## How It Works

The app follows the **MVVM** pattern. Views are bound to view models through properties and commands, with a `RelayCommand` behind every button. View models open the app's windows through the `IDialogService` interface, without knowing the window classes. The windows and services are registered in a **dependency injection** container when the app starts.

Behind the view models, the code is split into **three layers**. The entity layer holds the plain data classes, the data access layer talks to SQL Server, and the business logic layer sits between it and the view models. All database work goes through **stored procedures** called with parameters, so there are no SQL queries in the C# code.

The menu is shown two pages at a time, with three products on each page. Every search or filter change builds the pages again from the products that match. The allergen filter works both ways: it can keep only the products that contain all the selected allergens, or only those that contain none of them.

![Menu filtered to products without gluten](media/images/allergen_filter.png)

*The menu without gluten. Categories shrink to the products that are left, and each product still lists its other allergens.*

Besides single products, the restaurant offers set menus. A set menu has no stored price: it is the sum of its products minus the discount of that menu, rounded down. Products and set menus share the same stock, so the app works out how many portions can still be ordered by subtracting everything already in the cart, including the portions used by set menus.

The cart applies the restaurant's rules on top of the subtotal. Delivery is free from 100 RON, and a 15% discount is given for orders of at least 150 RON or to clients with at least five orders in the last 30 days. These values, together with the low stock limit, are read from `App.config`, so changing them needs no code change.

![Cart with free delivery and discount](media/images/cart.png)

*A cart over both limits: delivery costs nothing and the discount is taken from the subtotal. The first item is a set menu with its own discount already in the price.*

Placing an order gives it a unique code and an estimated delivery time, and lowers the stock of every product in it. What a user can do depends on their role. Guests can only browse, clients can order and see their order history, and employees also get the admin panel.

![Admin panel with all orders](media/images/admin_panel.png)

*The admin panel. Each order shows the client's contact details and a list for changing its status.*

## Key Features

* Menu shown as an open book, with page arrows and shortcuts to each category;
* Search by name and allergen filter, with or without the selected allergens;
* Product page with picture, portion size, price and description;
* Set menus with their own discount;
* Quantities limited by the stock that is left, with products marked as unavailable when it runs out;
* Order history with details and the option to cancel an order that was not delivered yet;
* Admin panel for order status, low stock, new products and the contents of set menus;
* Accounts with validated data and hashed passwords, plus guest access.

## Tech Stack

* Language: C# on .NET 8
* UI: WPF
* Database: SQL Server, accessed with Microsoft.Data.SqlClient
* Dependency injection: Microsoft.Extensions.Hosting

## How To Run The Application

### Prerequisites

- Windows
- .NET 8 SDK
- SQL Server Express, with the default instance name `SQLEXPRESS`
- SQL Server Management Studio

### Installation

1. Clone the repository
```bash
git clone https://github.com/RazvanSpataru05/Restaurant-Ordering-App-WPF
cd Restaurant-Ordering-App-WPF
```
2. Create the database. Open `Database/RestaurantDB.sql` in SQL Server Management Studio, connected to `localhost\SQLEXPRESS`, and execute it. The script creates `RestaurantDB` with its tables, stored procedures, products and set menus. If your instance has another name, change `Data Source` in `App.config`.
3. Build
```bash
dotnet build
```

### Running the app

```bash
dotnet run
```

Accounts created in the app are always client accounts. To open the admin panel, log in with the employee account found at the end of the database script.

## Project Background

This application was developed by [Spătaru Răzvan-Gabriel](https://github.com/RazvanSpataru05) as a project for **Advanced Programming Methods (APM)**, a 2nd year, 2nd semester course at **Transilvania University of Brașov (UNITBV)**.

The project is licensed under the [MIT License](LICENSE).

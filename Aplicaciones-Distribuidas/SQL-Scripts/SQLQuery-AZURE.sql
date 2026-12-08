create table products(
	id int identity(1,1) primary key,
	names varchar(100) not null,
	price decimal(10,2) not null,
	stock int not null,
	version int not null default 1
);

insert into products(names, price, stock) values
('Agua',0.25,10),
('Vaso',0.05,100)

create view products_vw as
select id,names,price,stock,version
from products;
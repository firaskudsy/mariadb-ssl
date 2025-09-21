-- This file will be executed by docker-entrypoint-initdb.d on first startup
CREATE DATABASE IF NOT EXISTS `exampledb`;
CREATE USER IF NOT EXISTS 'exampleuser'@'%' IDENTIFIED BY 'ChangeMePass';
GRANT ALL PRIVILEGES ON `exampledb`.* TO 'exampleuser'@'%';
FLUSH PRIVILEGES;

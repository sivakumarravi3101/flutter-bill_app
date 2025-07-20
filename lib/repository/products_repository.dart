import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/utils/drive_Backup_service.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';

class ProductRepository {
  static const _dbName = 'vinayagabilling';
  static const _producttable = 'productdetails';
  Future<void> copyDbToAppDir(File pickedFile) async {
    final appDir = await getApplicationDocumentsDirectory();
    final dbPath = '${appDir.path}/your_database_name.db';

    final copiedDb = await pickedFile.copy(dbPath);

    print('DB restored to: ${copiedDb.path}');
  }

  Future<File?> pickDbFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['db'],
    );

    if (result != null && result.files.single.path != null) {
      return File(result.files.single.path!);
    }

    return null;
  }

  static Future<Database> _database() async {
    final database = openDatabase(
      join(await getDatabasesPath(), _dbName),

      onCreate: (db, version) {
        return db.execute(
          'CREATE TABLE $_producttable(id INTEGER PRIMARY KEY, itemName TEXT,barcodeno INTEGER UNIQUE ,quantity REAL,cost REAL,price REAL,imagepath TEXT)',
        );
      },

      version: 1,
    );
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'your_database_name.db');
    return database;
  }

  //insert into table

  static Future<void> insertproducts(Products products) async {
    final db = await _database();
    //final dbPath = join(await getDatabasesPath(), _dbName);
    await db.insert(
      _producttable,
      products.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    // final backupService = DriveBackupService();
    // await backupService.uploadDatabase(dbFilePath: dbPath);
  }

  //read a table
  Future<List<Products>> getproduct() async {
    final db = await _database();
    final data = await db.query(_producttable);

    List<Products> showproducts =
        data
            .map(
              (e) => Products(
                id: e['id'] as int,
                itemName: e['itemName'] as String,
                barcodeno: e['barcodeno'] as int,
                quantity: (e['quantity'] as num).toDouble(),
                price: (e['price'] as num).toDouble(),
                cost: (e['cost'] as num).toDouble(),
                imagepath: e['imagepath'] as String,
              ),
            )
            .toList();
    return showproducts;
  }

  static Future<List<Products>> getproducts() async {
    final db = await _database();
    final data = await db.query(_producttable);

    List<Products> showproducts =
        data
            .map(
              (e) => Products(
                id: e['id'] as int,
                itemName: e['itemName'] as String,
                barcodeno: e['barcodeno'] as int,
                quantity: (e['quantity'] as num).toDouble(),
                price: (e['price'] as num).toDouble(),
                cost: (e['cost'] as num).toDouble(),
                imagepath: e['imagepath'] as String,
              ),
            )
            .toList();
    return showproducts;
  }

  static Future<bool> isBarcodeExists(String barcode) async {
    final db = await _database();
    final result = await db.query(
      _producttable,
      where: 'barcodeno=?',
      whereArgs: [barcode],
    );
    return result.isNotEmpty;
  }

  static Future<void> deleteProducts(int id) async {
    final db = await _database();
    await db.delete(_producttable, where: 'id = ?', whereArgs: [id]);
  }

  static Future<int> updateProduct(Products product) async {
    final db = await _database();
    return await db.update(
      _producttable,
      product.toMap(),
      where: 'id=?',
      whereArgs: [product.id],
    );
  }

  static Future<List<Products>?> fetchProducts(String fetchFromBarcode) async {
    final db = await _database();
    final result = await db.query(
      _producttable,
      where: 'barcodeno =?',
      whereArgs: [fetchFromBarcode],
    );
    print(result);
    List<Products> barcodeProduct =
        result
            .map(
              (e) => Products(
                id: e['id'] as int,
                itemName: e['itemName'] as String,
                barcodeno: e['barcodeno'] as int,
                quantity: e['quantity'] as double,
                price: e['price'] as double,
                cost: e['cost'] as double,
                imagepath: e['imagepath'] as String,
              ),
            )
            .toList();
    return barcodeProduct;
  }
}

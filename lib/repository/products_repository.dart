import 'package:flutter_application_1/models/productmodels.dart';
import 'package:flutter_application_1/repository/product_matcher.dart';
import 'package:flutter_application_1/utils/phonetic_engine.dart';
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

  // static Future<Database> _database() async {
  //   final database = openDatabase(
  //     join(await getDatabasesPath(), _dbName),

  //     onCreate: (db, version) {
  //       return db.execute(
  //         'CREATE TABLE $_producttable(id INTEGER PRIMARY KEY, itemName TEXT,barcodeno INTEGER UNIQUE ,quantity REAL,cost REAL,price REAL,imagepath TEXT)',
  //       );
  //     },

  //     version: 1,
  //   );
  //   final documentsDirectory = await getApplicationDocumentsDirectory();
  //   final path = join(documentsDirectory.path, 'your_database_name.db');
  //   return database;
  // }
  // Add to your existing ProductRepository class

  // ── DB version bump for migration ──────────
  static Future<Database> _database() async {
    return openDatabase(
      join(await getDatabasesPath(), _dbName),
      onCreate: (db, version) async {
        await db.execute('''
        CREATE TABLE $_producttable(
          id INTEGER PRIMARY KEY,
          itemName TEXT,
          barcodeno INTEGER UNIQUE,
          quantity REAL,
          cost REAL,
          price REAL,
          imagepath TEXT,
          unit TEXT,
          phonetic_en TEXT,
          phonetic_ta TEXT
        )
      ''');
        // Create index for fast phonetic search
        await db.execute(
          'CREATE INDEX idx_phonetic_en ON $_producttable(phonetic_en)',
        );
        await db.execute(
          'CREATE INDEX idx_phonetic_ta ON $_producttable(phonetic_ta)',
        );
      },
      // ← Bump version to trigger migration
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          // Add new columns to existing table
          await db.execute(
            'ALTER TABLE $_producttable ADD COLUMN phonetic_en TEXT',
          );
          await db.execute(
            'ALTER TABLE $_producttable ADD COLUMN phonetic_ta TEXT',
          );
          // Create indexes
          await db.execute(
            'CREATE INDEX idx_phonetic_en ON $_producttable(phonetic_en)',
          );
          await db.execute(
            'CREATE INDEX idx_phonetic_ta ON $_producttable(phonetic_ta)',
          );
          // Generate phonetic keys for existing products
          await _generatePhoneticForExisting(db);
        }
        // Version 3: added unit column
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE $_producttable ADD COLUMN unit TEXT');
          print('DB: Added unit column ✅');
        }
      },
      version: 3, // ← bump from 1 to 2
    );
  }

  // Generate phonetic keys for already existing products
  static Future<void> _generatePhoneticForExisting(Database db) async {
    final products = await db.query(_producttable);
    for (final product in products) {
      final name = product['itemName'] as String;
      final phoneticEn = PhoneticEngine.generateKey(name);
      final phoneticTa = PhoneticEngine.generateMixedKey(name);
      await db.update(
        _producttable,
        {'phonetic_en': phoneticEn, 'phonetic_ta': phoneticTa},
        where: 'id = ?',
        whereArgs: [product['id']],
      );
    }
    print('ProductRepository: Generated phonetic keys for existing products');
  }

  // ── NEW: Get all for matching ──────────────
  static Future<List<Products>> getAllForMatching() async {
    final db = await _database();
    final data = await db.query(
      _producttable,
      columns: [
        'id',
        'itemName',
        'price',
        'unit',
        'phonetic_en',
        'phonetic_ta',
      ],
    );
    return data.map((e) => Products.fromMap(e)).toList();
  }

  //insert into table

  static Future<void> insertproducts(Products product) async {
    final db = await _database();

    // Auto generate phonetic keys if not set
    final phoneticEn =
        product.phoneticEn ?? PhoneticEngine.generateKey(product.itemName);
    final phoneticTa =
        product.phoneticTa ?? PhoneticEngine.generateMixedKey(product.itemName);

    final productWithKeys = Products(
      id: product.id,
      itemName: product.itemName,
      barcodeno: product.barcodeno,
      quantity: product.quantity,
      cost: product.cost,
      price: product.price,
      imagepath: product.imagepath,
      unit: product.unit,
      phoneticEn: phoneticEn,
      phoneticTa: phoneticTa,
    );

    await db.insert(
      _producttable,
      productWithKeys.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    ProductMatcher.instance.invalidateCache();
    print('Inserted: ${product.itemName} → en:$phoneticEn ta:$phoneticTa');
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
                unit: e['unit'] as String,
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
                unit: e['unit'] as String?,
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

    // Regenerate phonetic when name might have changed
    final phoneticEn = PhoneticEngine.generateKey(product.itemName);
    final phoneticTa = PhoneticEngine.generateMixedKey(product.itemName);

    final updated = Products(
      id: product.id,
      itemName: product.itemName,
      barcodeno: product.barcodeno,
      quantity: product.quantity,
      cost: product.cost,
      price: product.price,
      imagepath: product.imagepath,
      unit: product.unit,
      phoneticEn: phoneticEn,
      phoneticTa: phoneticTa,
    );

    ProductMatcher.instance.invalidateCache();

    return await db.update(
      _producttable,
      updated.toMap(),
      where: 'id = ?',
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
                unit: e['unit'] as String?,
                imagepath: e['imagepath'] as String,
              ),
            )
            .toList();
    return barcodeProduct;
  }
}

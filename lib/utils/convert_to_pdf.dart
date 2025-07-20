import 'dart:io';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class BillItems {
  final String itemName;
  final double price;
  final double quantity;
  final double totalPrice;
  BillItems({
    required this.itemName,
    required this.price,
    required this.quantity,
  }) : totalPrice = quantity * price;
}

Future<void> shareBillAsTextFile(String billText, String customerName) async {
  final directory = await getTemporaryDirectory();
  final filePath = '${directory.path}/$customerName-bill.txt';
  final file = File(filePath);

  await file.writeAsString(billText);

  await Share.shareXFiles(
    [XFile(file.path)],
    text: 'Here is your bill for $customerName',
    subject: 'Customer Bill',
  );
}

// Future<void> generatePdfFromProducts(
//   List<BillItems> items,
//   double total,
//   BuildContext context,
//   String? name,
// ) async {
//   final pdf = pw.Document();

//   // final ttf =
//   //     await PdfGoogleFonts.notoSansTamilRegular(); // You can also use custom TTF like below:
//   final fontData = await rootBundle.load("fonts/NotoSansTamil-Regular.ttf");
//   final ttf = pw.Font.ttf(fontData);
//   pdf.addPage(
//     pw.Page(
//       // Use 80mm width and estimate a height (or calculate dynamically)
//       pageFormat: PdfPageFormat.roll80,
//       build: (pw.Context context) {
//         return pw.Column(
//           crossAxisAlignment: pw.CrossAxisAlignment.center,
//           children: [
//             pw.Text(
//               "     SRI VINAYAGA MALIGAI",
//               style: pw.TextStyle(fontSize: 14, font: ttf),
//             ),
//             pw.Text(
//               "Mobile: 9788106193",
//               style: pw.TextStyle(fontSize: 10, font: ttf),
//             ),
//             pw.Text(
//               "Address: no:2 periyanayagi kovil street varichikudy",
//               style: pw.TextStyle(fontSize: 8, font: ttf),
//             ),
//             pw.SizedBox(height: 10),
//             pw.Text(
//               "$name Product Report",
//               style: pw.TextStyle(fontSize: 12, font: ttf),
//             ),
//             pw.SizedBox(height: 10),
//             pw.Table.fromTextArray(
//               headers: ["Name", "Qty", "Price", 'Total'],
//               data: [
//                 ...items.map(
//                   (product) => [
//                     product.itemName,
//                     product.quantity,
//                     product.price.toStringAsFixed(2),
//                     product.totalPrice.toStringAsFixed(2),
//                   ],
//                 ),
//               ],
//               headerStyle: pw.TextStyle(
//                 fontWeight: pw.FontWeight.bold,
//                 font: ttf,
//                 fontSize: 10,
//               ),
//               cellStyle: pw.TextStyle(font: ttf, fontSize: 10),
//               cellAlignment: pw.Alignment.centerLeft,
//               border: pw.TableBorder.all(width: 0.25),
//             ),
//             pw.SizedBox(height: 10),
//             pw.Row(
//               mainAxisAlignment: pw.MainAxisAlignment.end,
//               children: [
//                 pw.Container(
//                   padding: const pw.EdgeInsets.all(4),
//                   decoration: pw.BoxDecoration(
//                     border: pw.Border.all(width: 0.5, color: PdfColors.grey300),
//                   ),
//                   child: pw.Text(
//                     'Total: ₹${total.toStringAsFixed(2)}',
//                     style: pw.TextStyle(
//                       font: ttf,
//                       fontSize: 12,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         );
//       },
//     ),
//   );
//   Navigator.push(
//     context,
//     MaterialPageRoute(
//       builder:
//           (context) => Scaffold(
//             appBar: AppBar(
//               title: Text("$name BILL"),
//               actions: [
//                 IconButton(
//                   icon: Icon(Icons.share),
//                   onPressed: () async {
//                     final bytes = await pdf.save();
//                     final dir = await getTemporaryDirectory();
//                     final file = File('${dir.path}/$name.pdf');
//                     await file.writeAsBytes(bytes);
//                     await Share.shareXFiles([
//                       XFile(file.path),
//                     ], text: "Here is your invoice.");
//                   },
//                 ),
//               ],
//             ),
//             body: PdfPreview(build: (format) async => pdf.save()),
//           ),
//     ),
//   );

//   final outputDir = await getTemporaryDirectory();
//   final file = File("${outputDir.path}/invoice.pdf");
//   await file.writeAsBytes(await pdf.save());

//   await Printing.layoutPdf(
//     usePrinterSettings: true,
//     onLayout: (PdfPageFormat format) async => pdf.save(),
//   );
// }
// Future<Uint8List> generateBillImage(
//   List<BillItems> items,
//   double total,
//   String? name,
// ) async {
//   final pdf = pw.Document();

//   final fontData = await rootBundle.load("fonts/NotoSansTamil-Regular.ttf");
//   final ttf = pw.Font.ttf(fontData);

//   pdf.addPage(
//     pw.Page(
//       pageFormat: PdfPageFormat.roll80,
//       build: (pw.Context context) {
//         return pw.Column(
//           crossAxisAlignment: pw.CrossAxisAlignment.center,
//           children: [
//             pw.Text("     SRI VINAYAGA MALIGAI", style: pw.TextStyle(fontSize: 14, font: ttf)),
//             pw.Text("Mobile: 9788106193", style: pw.TextStyle(fontSize: 10, font: ttf)),
//             pw.Text("Address: no:2 periyanayagi kovil street varichikudy", style: pw.TextStyle(fontSize: 8, font: ttf)),
//             pw.SizedBox(height: 10),
//             pw.Text("$name Product Report", style: pw.TextStyle(fontSize: 12, font: ttf)),
//             pw.SizedBox(height: 10),
//             pw.Table.fromTextArray(
//               headers: ["Name", "Qty", "Price", "Total"],
//               data: items.map((product) => [
//                 product.itemName,
//                 product.quantity,
//                 product.price.toStringAsFixed(2),
//                 product.totalPrice.toStringAsFixed(2),
//               ]).toList(),
//               headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf, fontSize: 10),
//               cellStyle: pw.TextStyle(font: ttf, fontSize: 10),
//               cellAlignment: pw.Alignment.centerLeft,
//               border: pw.TableBorder.all(width: 0.25),
//             ),
//             pw.SizedBox(height: 10),
//             pw.Row(
//               mainAxisAlignment: pw.MainAxisAlignment.end,
//               children: [
//                 pw.Container(
//                   padding: const pw.EdgeInsets.all(4),
//                   decoration: pw.BoxDecoration(
//                     border: pw.Border.all(width: 0.5, color: PdfColors.grey300),
//                   ),
//                   child: pw.Text(
//                     'Total: ₹${total.toStringAsFixed(2)}',
//                     style: pw.TextStyle(
//                       font: ttf,
//                       fontSize: 12,
//                       fontWeight: pw.FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         );
//       },
//     ),
//   );

//   // ✅ Save PDF as bytes
//   final pdfBytes = await pdf.save();

//   // ✅ Convert PDF page to raster image using `PdfRaster`
//   final pdfRaster = await PdfRaster.fromData(pdfBytes);
//   final rasterPage = await pdfRaster.getPage(1); // 1-based index

//   final imageBytes = await rasterPage.render();

//   return imageBytes;
// }

String generateBillText(List<BillItems> items, double total, String? name) {
  final buffer = StringBuffer();

  buffer.writeln("     SRI VINAYAGA MALIGAI");
  buffer.writeln("  Mobile: 9788106193");
  buffer.writeln("  Address: no:2 periyanayagi kovil street varichikudy");
  buffer.writeln("--------------------------------");
  buffer.writeln("Customer: $name");
  buffer.writeln("Item         Qty   Price   Total");
  buffer.writeln("--------------------------------");

  for (var item in items) {
    final name = item.itemName.padRight(10).substring(0, 10);
    final qty = item.quantity.toStringAsFixed(0).padLeft(3);
    final price = item.price.toStringAsFixed(2).padLeft(7);
    final totalItem = item.totalPrice.toStringAsFixed(2).padLeft(7);
    buffer.writeln("$name $qty $price $totalItem");
  }

  buffer.writeln("--------------------------------");
  buffer.writeln("Total: ₹${total.toStringAsFixed(2)}");
  buffer.writeln("--------------------------------");
  buffer.writeln("   THANK YOU, VISIT AGAIN!");

  return buffer.toString();
}

final printer = BlueThermalPrinter.instance;
void printBill(List<BillItems> items, double total, String name) async {
  //final isConnected = await printer.isConnected ?? false;

  // if (!isConnected) {
  //   // 🔧 Show a dialog or message
  //   print("Printer not connected.");
  //   // Optionally prompt connection
  //   printer.getBondedDevices().then((devices) {
  //     // Print list or prompt user to select
  //     print("Paired devices: $devices");
  //   });
  //   return;
  // }
  final printer = BlueThermalPrinter.instance;

  // 1. Get bonded (paired) printers
  List<BluetoothDevice> devices = await printer.getBondedDevices();

  // 2. User selects one device (you must show a list UI or hardcode a known printer)
  BluetoothDevice selectedDevice = devices.first;

  // 3. Connect to that device (REQUIRED)
  await printer.connect(selectedDevice);

  // 4. Now safe to print
  bool isConnected = await printer.isConnected ?? false;
  if (isConnected) {
    printer.printNewLine();
    printer.printCustom("Hello Printer", 1, 0);
  }

  final billText = generateBillText(items, total, name);

  printer.printNewLine();
  printer.printCustom(billText, 1, 0); // font size 1, alignment left
  printer.printNewLine();
  printer.printNewLine();
  printer.paperCut();

  print(billText); // Debug output
}

Future<void> generatePdfFromProducts(
  List<BillItems> items,
  double total,
  BuildContext context,
  String? name,
) async {
  final pdf = pw.Document();
  final fontData = await rootBundle.load("fonts/NotoSansTamil-Regular.ttf");
  final ttf = pw.Font.ttf(fontData);

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              "     SRI VINAYAGA MALIGAI",
              style: pw.TextStyle(fontSize: 14, font: ttf),
            ),
            pw.Text(
              "Mobile: 9788106193",
              style: pw.TextStyle(fontSize: 10, font: ttf),
            ),
            pw.Text(
              "Address: no:2 periyanayagi kovil street varichikudy",
              style: pw.TextStyle(fontSize: 8, font: ttf),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              "$name Bill Report",
              style: pw.TextStyle(fontSize: 12, font: ttf),
            ),
            pw.SizedBox(height: 10),
            pw.Table.fromTextArray(
              headers: ["Name", "Qty", "Price", 'Total'],
              data: [
                ...items.map(
                  (product) => [
                    product.itemName,
                    product.quantity,
                    product.price.toStringAsFixed(2),
                    product.totalPrice.toStringAsFixed(2),
                  ],
                ),
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                font: ttf,
                fontSize: 10,
              ),
              cellStyle: pw.TextStyle(font: ttf, fontSize: 10),
              cellAlignment: pw.Alignment.centerLeft,
              border: pw.TableBorder.all(width: 0.25),
            ),
            pw.SizedBox(height: 10),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Container(
                  padding: const pw.EdgeInsets.all(4),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.5, color: PdfColors.grey300),
                  ),
                  child: pw.Text(
                    'Total: ₹${total.toStringAsFixed(2)}',
                    style: pw.TextStyle(
                      font: ttf,
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );

  Navigator.push(
    context,
    MaterialPageRoute(
      builder:
          (context) => Scaffold(
            appBar: AppBar(
              title: Text("$name BILL"),
              actions: [
                // Share Icon
                IconButton(
                  icon: Icon(Icons.share),
                  onPressed: () async {
                    final bytes = await pdf.save();
                    final dir = await getTemporaryDirectory();
                    final file = File('${dir.path}/$name.pdf');
                    await file.writeAsBytes(bytes);
                    await Share.shareXFiles([
                      XFile(file.path),
                    ], text: "Here is your invoice.");
                  },
                ),

                IconButton(
                  icon: Icon(Icons.print),
                  onPressed: () async {
                    String billText = generateBillText(items, total, name);
                    await shareBillAsTextFile(billText, name!);
                  },
                ),
              ],
            ),
            body: PdfPreview(build: (format) async => pdf.save()),
          ),
    ),
  );

  final outputDir = await getTemporaryDirectory();
  final file = File("${outputDir.path}/invoice.pdf");
  await file.writeAsBytes(await pdf.save());

  await Printing.layoutPdf(
    usePrinterSettings: true,
    onLayout: (PdfPageFormat format) async => pdf.save(),
  );
}

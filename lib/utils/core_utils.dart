import 'package:flutter/material.dart';

abstract class CoreUtils {
  const CoreUtils();
  static void addProductAlert(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Icon(Icons.warning_amber_sharp, color: Colors.red),
              Expanded(
                child: Text(
                  overflow: TextOverflow.fade,
                  maxLines: 1,
                  'சேர்க்கையில் ஏதோ தவறு',
                  style: TextStyle(fontSize: 17, color: Colors.redAccent[100]),
                ),
              ),
            ],
          ),
          content: Text(
            'அனைத்து புலங்களும் மதிப்புகளால் நிரப்பப்பட்டுள்ளதா என்பதை மீண்டும் ஒருமுறை சரிபார்க்கவும்',
          ),
        );
      },
    );
  }

  static void addProductSuccess(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Color.fromRGBO(255, 255, 255, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.store, color: Colors.green, weight: 20, size: 20),
              Expanded(
                child: Text(
                  overflow: TextOverflow.fade,
                  maxLines: 1,
                  'வெற்றிகரமாக சேர்க்கப்பட்டது',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          content: Text(
            'தயாரிப்புகள் வெற்றிகரமாக உங்கள் கடைகளில் சேர்க்கப்பட்டன✅ ',
          ),
        );
      },
    );
  }

  static void checkBarcodeExists(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Color.fromRGBO(255, 255, 255, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                Icons.cancel_rounded,
                color: Colors.redAccent,
                weight: 20,
                size: 20,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  'பார்கோடு ஏற்கனவே உள்ளது',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          content: Text(
            'உருப்படி பார்கோடு ஏற்கனவே உள்ளது பார்கோடு புலத்தில் புதிய பார்கோடு ஒதுக்கவும் ',
          ),
        );
      },
    );
  }

  static void checkBarcodeNotExists(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Color.fromRGBO(255, 255, 255, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                Icons.cancel_rounded,
                color: Colors.redAccent,
                weight: 20,
                size: 20,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  'பார்கோடு இல்லை ',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          content: Text('உள்ளிட்ட பார்கோடு அட்டவணையில் இல்லை'),
        );
      },
    );
  }

  static void invalidInputError(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Color.fromRGBO(255, 255, 255, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                Icons.cancel_rounded,
                color: Colors.redAccent,
                weight: 20,
                size: 20,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  'தவறாக ஒதுக்கப்பட்டுள்ளது',
                  style: TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          content: Text(
            'விலை, அளவு,செலவு புலங்கள் இரட்டிப்பாக இருக்க வேண்டும் மற்றும் பார்கோடு ஒரு முழு எண்ணாக இருக்க வேண்டும் வார்த்தைகள் அல்ல \nபுலங்களை மீண்டும் ஒருமுறை சரிபார்க்கவும் ',
          ),
        );
      },
    );
  }

  static void successfullyUpdated(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Color.fromRGBO(255, 255, 255, 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(Icons.store, color: Colors.green, weight: 20, size: 20),
              Expanded(
                child: Text(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  'தயாரிப்புகள் புதுப்பிக்கப்பட்டன',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          content: Text('தயாரிப்பு விவரங்கள் வெற்றிகரமாக மாறிவிட்டன✅ '),
        );
      },
    );
  }

  static void addProductSnackBar(BuildContext context) {
    final snackBar = SnackBar(
      content: Container(
        height: 40,
        decoration: BoxDecoration(),
        child: Text('பொருள் வெற்றிகரமாக பையில் சேர்க்கப்பட்டது'),
      ),
      backgroundColor: Colors.lightGreen,
      duration: Duration(seconds: 1),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  static Future<bool?> deleteProductConfirm(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            backgroundColor: Color.fromRGBO(255, 255, 255, 1),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  color: Colors.redAccent,
                  weight: 20,
                  size: 20,
                ),
                Expanded(
                  child: Text(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    ' பொருட்களை நீக்கவா?',
                    style: TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            content: Text('உருப்படிகளை நீக்குவதை உறுதி செய்கிறீர்களா '),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false), // No
                child: Text('இல்லை'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true), // Yes
                child: Text('ஆம் '),
              ),
            ],
          ),
    );
  }
}

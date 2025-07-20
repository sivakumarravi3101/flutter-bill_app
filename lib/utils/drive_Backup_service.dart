import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}

class DriveBackupService {
  final _googleSignIn = GoogleSignIn(
    scopes: ['https://www.googleapis.com/auth/drive.file'],
  );

  Future<void> uploadDatabase({required String dbFilePath}) async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        print("User cancelled sign-in");
        return;
      }

      final authHeaders = await account.authHeaders;
      final client = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(client);

      final dbFile = File(dbFilePath);
      final driveFile =
          drive.File()
            ..name =
                'my_database_backup.db'; // You can include a timestamp if you want
      final media = drive.Media(dbFile.openRead(), await dbFile.length());

      await driveApi.files.create(driveFile, uploadMedia: media);
      print("Database uploaded successfully to Google Drive.");
    } catch (e) {
      print("Error uploading to Drive: $e");
    }
  }
}

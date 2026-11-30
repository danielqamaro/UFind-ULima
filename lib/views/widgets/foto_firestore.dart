import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ufind/services/fotos_remotas_service.dart';

class FotoFirestore extends StatelessWidget {
  const FotoFirestore({
    super.key,
    required this.ruta,
    required this.fallback,
    this.fit = BoxFit.cover,
  });
  final String ruta;
  final Widget fallback;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    initialData: FirebaseAuth.instance.currentUser,
    builder: (context, auth) {
      if (auth.data == null || !FotosRemotasService.esReferencia(ruta)) {
        return fallback;
      }
      return _ImagenDocumento(
        key: ValueKey('${auth.data!.uid}:$ruta'),
        ruta: ruta,
        fallback: fallback,
        fit: fit,
      );
    },
  );
}

class _ImagenDocumento extends StatefulWidget {
  const _ImagenDocumento({
    super.key,
    required this.ruta,
    required this.fallback,
    required this.fit,
  });
  final String ruta;
  final Widget fallback;
  final BoxFit fit;
  @override
  State<_ImagenDocumento> createState() => _ImagenDocumentoState();
}

class _ImagenDocumentoState extends State<_ImagenDocumento> {
  late final _stream = FirebaseFirestore.instance
      .doc(widget.ruta.substring(FotosRemotasService.prefijo.length))
      .snapshots(includeMetadataChanges: true);
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError || snapshot.data?.metadata.isFromCache != false) {
            return widget.fallback;
          }
          final datos = snapshot.data?.data()?['datos'];
          if (datos is! Blob) return widget.fallback;
          return Image.memory(
            datos.bytes,
            fit: widget.fit,
            gaplessPlayback: false,
            errorBuilder: (_, _, _) => widget.fallback,
          );
        },
      );
}

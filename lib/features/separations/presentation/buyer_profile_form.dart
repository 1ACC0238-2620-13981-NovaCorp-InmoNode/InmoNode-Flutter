import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:inmonode/core/files/photo_file.dart';
import 'package:inmonode/core/network/api_exception.dart';
import 'package:inmonode/core/network/storage_upload.dart';
import 'package:inmonode/core/widgets/document_actions.dart';
import 'package:inmonode/features/separations/infrastructure/buyer_api.dart';

/// A JPG or PNG photo of the identity document. iOS filters its file picker by type identifier, and
/// file_selector refuses a group without them there; Android and the web filter by extension.
const identityPhotoTypes = XTypeGroup(
  label: 'Documento de identidad',
  extensions: ['jpg', 'jpeg', 'png'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
);

Future<XFile?> pickIdentityPhoto() =>
    openFile(acceptedTypeGroups: [identityPhotoTypes]);

/// The buyer's profile that their earlier separations registered, or null before the first one (US-19,
/// Scenario 3).
Future<Map<String, dynamic>?> loadBuyerProfile(BuyerApi api) async {
  try {
    return await api.get('buyer-profile') as Map<String, dynamic>;
  } on ApiException catch (e) {
    if (e.code == 'BUYER_PROFILE_NOT_FOUND') return null;
    rethrow;
  }
}

/// The buyer's document, full name, phone and a photo of the document (US-19, Scenario 3), as the
/// separation asks for them and the profile corrects them. The first time they are typed and the photo
/// is attached; afterwards they come filled in and a new photo is optional.
///
/// The page that shows it saves through [BuyerProfileFormState.save], with a [GlobalKey].
class BuyerProfileForm extends StatefulWidget {
  final BuyerApi api;

  /// What [loadBuyerProfile] answered: null while the buyer has registered nothing.
  final Map<String, dynamic>? profile;

  /// Asks the buyer for the photo; null when they close the picker.
  final Future<XFile?> Function() pickFile;

  /// Opens the photo already registered in the browser or the device's viewer.
  final Future<bool> Function(String url) openLink;

  const BuyerProfileForm({
    super.key,
    required this.api,
    this.profile,
    this.pickFile = pickIdentityPhoto,
    this.openLink = openDocument,
  });

  @override
  State<BuyerProfileForm> createState() => BuyerProfileFormState();
}

class BuyerProfileFormState extends State<BuyerProfileForm> {
  final form = GlobalKey<FormState>();

  /// The data as the backend last answered them; null until they are first saved.
  late Map<String, dynamic>? current = widget.profile;

  late String documentType = current?['documentType'] as String? ?? 'DNI';
  late final number = TextEditingController(
    text: current?['documentNumber'] as String?,
  );
  late final name = TextEditingController(
    text: current?['fullName'] as String?,
  );
  late final phone = TextEditingController(text: current?['phone'] as String?);

  /// The photo picked here, with its own id: a retry of the same photo writes the same file.
  Uint8List? photo;
  String? photoType;
  String photoId = const Uuid().v4();

  @override
  void dispose() {
    number.dispose();
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  int get documentLength => documentType == 'RUC' ? 11 : 8;

  Map<String, String> get typedData => {
    'documentType': documentType,
    'documentNumber': number.text.trim(),
    'fullName': name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
    'phone': phone.text.replaceAll(RegExp(r'[\s.()-]'), ''),
  };

  /// A photo that cannot be sent is not kept: the buyer hears why at once.
  Future<bool> choosePhoto() async {
    final file = await widget.pickFile();
    if (file == null) return false;
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxPhotoBytes) {
      throw const FormatException(
        'La foto debe pesar hasta 5 MB. Elige una más liviana.',
      );
    }
    final type = photoContentType(bytes);
    if (type == null) {
      throw const FormatException(
        'Formato no admitido: adjunta una foto JPG o PNG del documento.',
      );
    }
    setState(() {
      photo = bytes;
      photoType = type;
      photoId = const Uuid().v4();
    });
    return true;
  }

  /// Saves the data when they are new or changed. False when a field is wrong, which the form marks;
  /// a FormatException tells the buyer what else is missing.
  Future<bool> save() async {
    if (!form.currentState!.validate()) return false;
    final bytes = photo;
    final saved = current;
    if (bytes == null && saved == null) {
      throw const FormatException(
        'Adjunta una foto de tu documento de identidad.',
      );
    }
    final data = typedData;
    final unchanged =
        bytes == null &&
        saved != null &&
        data.entries.every((entry) => saved[entry.key] == entry.value);
    if (unchanged) return true;
    Map<String, dynamic>? identityDocument;
    if (bytes != null) {
      identityDocument = {
        'documentId': photoId,
        'contentType': photoType,
        'sizeBytes': bytes.length,
      };
      final signed = await widget.api.post(
        'buyer-profile/identity-document/upload-url',
        identityDocument,
      ) as Map<String, dynamic>;
      await putToStorage(signed, bytes);
    }
    final Object? answer;
    try {
      answer = await widget.api.put('buyer-profile', {
        ...data,
        'identityDocument': identityDocument,
      });
    } on ApiException catch (e) {
      if (e.code != 'IDENTITY_DOCUMENT_FILE_NOT_UPLOADED') rethrow;
      throw const FormatException(
        'No se pudo registrar la foto del documento. Vuelve a adjuntarla.',
      );
    }
    if (mounted) {
      setState(() {
        current = answer is Map<String, dynamic> ? answer : current;
        photo = null;
        photoType = null;
        photoId = const Uuid().v4();
      });
    }
    return true;
  }

  /// The document type, its number, the name and the phone.
  List<Widget> _dataFields() => [
    SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'DNI', label: Text('DNI')),
        ButtonSegment(value: 'RUC', label: Text('RUC')),
      ],
      selected: {documentType},
      onSelectionChanged: (selection) =>
          setState(() => documentType = selection.single),
    ),
    const SizedBox(height: 12),
    TextFormField(
      controller: number,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: documentLength,
      decoration: InputDecoration(
        labelText: 'Número de $documentType',
        helperText: '$documentLength dígitos',
      ),
      validator: (value) =>
          RegExp('^\\d{$documentLength}\$').hasMatch(value ?? '')
          ? null
          : 'Ingresa los $documentLength dígitos de tu $documentType.',
    ),
    TextFormField(
      controller: name,
      maxLength: 200,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: documentType == 'RUC'
            ? 'Razón social o nombre completo'
            : 'Nombre completo',
      ),
      validator: (value) => (value ?? '').trim().isEmpty
          ? 'Ingresa tu nombre como figura en el documento.'
          : null,
    ),
    TextFormField(
      controller: phone,
      keyboardType: TextInputType.phone,
      decoration: const InputDecoration(
        labelText: 'Teléfono',
        helperText: 'Por ejemplo, 987 654 321',
      ),
      validator: (value) =>
          RegExp(r'^\+?\d{7,15}$')
              .hasMatch((value ?? '').replaceAll(RegExp(r'[\s.()-]'), ''))
          ? null
          : 'Ingresa un teléfono de 7 a 15 dígitos.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final registered = current?['identityDocument'] as Map<String, dynamic>?;
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A form as wide as a phone also on the web, where the page column reaches 960.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _dataFields(),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Foto de tu documento de identidad',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          if (photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                photo!,
                height: 160,
                semanticLabel: 'Foto del documento de identidad adjuntada',
                // A damaged file still starts like a photo: the buyer is told instead of a broken box.
                errorBuilder: (_, _, _) => const Text(
                  'No se puede mostrar la vista previa de esta foto. Revisa que '
                  'sea la de tu documento o adjunta otra.',
                ),
              ),
            ),
            const SizedBox(height: 8),
          ] else if (registered != null)
            Text(
              'Ya registraste una foto de tu documento. Adjunta otra solo si '
              'cambió.',
              style: theme.textTheme.bodyMedium,
            )
          else
            Text('JPG o PNG de hasta 5 MB.', style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              AsyncAction(
                label: photo == null && registered == null
                    ? 'Adjuntar foto del documento'
                    : 'Cambiar foto',
                action: choosePhoto,
              ),
              if (photo == null && registered?['url'] != null)
                AsyncAction(
                  label: 'Ver foto registrada',
                  action: () => widget.openLink(registered!['url'] as String),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

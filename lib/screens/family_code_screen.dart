import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/storage_service.dart';

/// Pantalla que se muestra la primera vez que se abre la app.
///
/// Permite generar un código de familia nuevo o ingresar uno existente para
/// compartir una heladera entre varios celulares. El código queda guardado
/// localmente y se usa como `householdId` en Firestore.
class FamilyCodeScreen extends StatefulWidget {
  const FamilyCodeScreen({
    super.key,
    required this.firestore,
    required this.profile,
    required this.onCodeReady,
  });

  final FirebaseFirestore firestore;
  final UserProfile profile;
  final ValueChanged<String> onCodeReady;

  @override
  State<FamilyCodeScreen> createState() => _FamilyCodeScreenState();
}

class _FamilyCodeScreenState extends State<FamilyCodeScreen> {
  final _codeController = TextEditingController();
  final _storage = StorageService();

  bool _isGenerating = false;
  bool _isValidating = false;
  String? _error;
  String? _successMessage;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  String _generateCode() {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  Future<void> _generateAndSave() async {
    setState(() {
      _isGenerating = true;
      _error = null;
      _successMessage = null;
    });

    try {
      for (var attempt = 0; attempt < 5; attempt++) {
        final code = _generateCode();
        final snapshot = await widget.firestore
            .collection('households')
            .doc(code)
            .get();

        if (!snapshot.exists) {
          // Crear el hogar vacío para reservar el código.
          await widget.firestore.collection('households').doc(code).set({
            'createdAt': FieldValue.serverTimestamp(),
            'createdBy': widget.profile.id,
            'createdByName': widget.profile.name,
          });

          await _storage.saveHouseholdId(code);

          if (!mounted) return;
          setState(() {
            _isGenerating = false;
            _successMessage = 'Código creado: $code';
          });

          await Future.delayed(const Duration(seconds: 1));
          widget.onCodeReady(code);
          return;
        }
      }

      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _error = 'No se pudo generar un código disponible. Intentá de nuevo.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isGenerating = false;
        _error = 'No se pudo generar el código: $error';
      });
    }
  }

  Future<void> _validateAndSave(String code) async {
    final clean = code.trim().toUpperCase();
    if (clean.isEmpty || clean.length < 4) {
      setState(() => _error = 'Ingresá un código válido.');
      return;
    }

    setState(() {
      _isValidating = true;
      _error = null;
      _successMessage = null;
    });

    try {
      final snapshot = await widget.firestore
          .collection('households')
          .doc(clean)
          .get();

      if (!snapshot.exists) {
        if (!mounted) return;
        setState(() {
          _isValidating = false;
          _error = 'El código de familia no existe.';
        });
        return;
      }

      await _storage.saveHouseholdId(clean);

      if (!mounted) return;
      setState(() {
        _isValidating = false;
        _successMessage = 'Código vinculado: $clean';
      });

      await Future.delayed(const Duration(seconds: 1));
      widget.onCodeReady(clean);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isValidating = false;
        _error = 'No se pudo validar el código: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu heladera familiar'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        Icons.kitchen_rounded,
                        size: 40,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    '¿Con quién compartís la heladera?',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Cada familia tiene un código. Quien lo crea es el dueño de '
                    'la heladera y los demás se unen ingresando ese mismo código. '
                    'Los cambios se sincronizan en todos los celulares.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_successMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _successMessage!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: _isGenerating ? null : _generateAndSave,
                    child: _isGenerating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Generar mi código de familia'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'O',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _codeController,
                    enabled: !_isValidating,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 6,
                    onSubmitted: _validateAndSave,
                    decoration: InputDecoration(
                      labelText: 'Código de familia',
                      hintText: 'ABC123',
                      counterText: '',
                      filled: true,
                      fillColor:
                          scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: scheme.primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _isValidating
                        ? null
                        : () => _validateAndSave(_codeController.text),
                    child: _isValidating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Ingresar código existente'),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Tu perfil es ${widget.profile.name} y quedará registrado en '
                    'cada cambio que hagas.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

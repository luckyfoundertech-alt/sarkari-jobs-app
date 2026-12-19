import 'package:flutter/material.dart';
import 'auth_service.dart';

class AuthScreen extends StatefulWidget {
  final ValueChanged<AuthUser> onAuthenticated;
  const AuthScreen({super.key, required this.onAuthenticated});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _register = false, _accepted = false, _busy = false, _hide = true;
  String? _error;

  @override
  void dispose() { _name.dispose(); _email.dispose(); _phone.dispose(); _password.dispose(); _confirm.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_register && !_accepted) { setState(() => _error = 'Please accept the Terms & Conditions and Privacy Policy.'); return; }
    setState(() { _busy = true; _error = null; });
    try {
      final user = _register
        ? await AuthService.register(_name.text, _email.text, _password.text)
        : await AuthService.login(_email.text, _password.text);
      if (_register) await AuthService.saveProfile(name: _name.text.trim(), phone: _phone.text.trim());
      widget.onAuthenticated(user);
    } catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _forgot() async {
    if (_email.text.trim().isEmpty) { setState(() => _error = 'Enter your registered email first.'); return; }
    setState(() { _busy = true; _error = null; });
    try { await AuthService.resetPassword(_email.text); if (mounted) setState(() => _error = 'Password reset email sent. Check your inbox.'); }
    catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: Container(width: 82, height: 82, decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 44))),
      const SizedBox(height: 18),
      Text(_register ? 'Create your account' : 'Welcome back', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text('Your government job search, organised.', textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
      const SizedBox(height: 26),
      if (_register) ...[
        TextFormField(controller: _name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)), validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Mobile number', prefixIcon: Icon(Icons.phone_outlined)), validator: (v) => (v == null || !RegExp(r'^\+?[0-9 ]{10,15}).hasMatch(v.trim())) ? 'Enter a valid mobile number' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)), validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+).hasMatch(v.trim())) ? 'Enter a valid email' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _hide, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _hide = !_hide), icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null),
      if (_register) ...[
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _hide, decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_reset_outlined)), validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false), controlAffinity: ListTileControlAffinity.leading, title: const Text('I agree to the Terms & Conditions and Privacy Policy', style: TextStyle(fontSize: 12))),
        TextButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Terms & Conditions'), content: const SingleChildScrollView(child: Text('Sarkari Jobs is an independent information service and is not affiliated with any government body. Job notices are sourced from public official websites. Users must verify eligibility, dates, fees and application instructions from the original notification. The app does not guarantee recruitment, vacancy availability or selection and does not submit applications on a user’s behalf. Users must provide accurate account details and keep login credentials confidential. Use of the service is subject to applicable laws.')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])), child: const Text('Read Terms & Conditions')),
      ],
      if (!_register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: cs.error))),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _submit, child: Padding(padding: const EdgeInsets.all(14), child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_register ? 'Create account' : 'Sign in'))),
      TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }), child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create account')),
      if (!AuthService.configured) const Text('Account services need Firebase setup before sign-in can work.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.orange)),
    ]))))));
  }
}
).hasMatch(v.trim())) ? 'Enter a valid mobile number' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)), validator: (v) => (v == null || !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(v.trim())) ? 'Enter a valid email' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _hide, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _hide = !_hide), icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null),
      if (_register) ...[
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _hide, decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_reset_outlined)), validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false), controlAffinity: ListTileControlAffinity.leading, title: const Text('I agree to the Terms & Conditions and Privacy Policy', style: TextStyle(fontSize: 12))),
        TextButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Terms & Conditions'), content: const SingleChildScrollView(child: Text('Sarkari Jobs is an independent information service and is not affiliated with any government body. Job notices are sourced from public official websites. Users must verify eligibility, dates, fees and application instructions from the original notification. The app does not guarantee recruitment, vacancy availability or selection and does not submit applications on a user’s behalf. Users must provide accurate account details and keep login credentials confidential. Use of the service is subject to applicable laws.')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])), child: const Text('Read Terms & Conditions')),
      ],
      if (!_register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: cs.error))),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _submit, child: Padding(padding: const EdgeInsets.all(14), child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_register ? 'Create account' : 'Sign in'))),
      TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }), child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create account')),
      if (!AuthService.configured) const Text('Account services need Firebase setup before sign-in can work.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.orange)),
    ]))))));
  }
}
).hasMatch(v.trim())) ? 'Enter a valid email' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _hide, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _hide = !_hide), icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null),
      if (_register) ...[
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _hide, decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_reset_outlined)), validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false), controlAffinity: ListTileControlAffinity.leading, title: const Text('I agree to the Terms & Conditions and Privacy Policy', style: TextStyle(fontSize: 12))),
        TextButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Terms & Conditions'), content: const SingleChildScrollView(child: Text('Sarkari Jobs is an independent information service and is not affiliated with any government body. Job notices are sourced from public official websites. Users must verify eligibility, dates, fees and application instructions from the original notification. The app does not guarantee recruitment, vacancy availability or selection and does not submit applications on a user’s behalf. Users must provide accurate account details and keep login credentials confidential. Use of the service is subject to applicable laws.')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])), child: const Text('Read Terms & Conditions')),
      ],
      if (!_register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: cs.error))),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _submit, child: Padding(padding: const EdgeInsets.all(14), child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_register ? 'Create account' : 'Sign in'))),
      TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }), child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create account')),
      if (!AuthService.configured) const Text('Account services need Firebase setup before sign-in can work.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.orange)),
    ]))))));
  }
}
).hasMatch(v.trim())) ? 'Enter a valid mobile number' : null),
        const SizedBox(height: 12),
      ],
      TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)), validator: (v) => (v == null || !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(v.trim())) ? 'Enter a valid email' : null),
      const SizedBox(height: 12),
      TextFormField(controller: _password, obscureText: _hide, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _hide = !_hide), icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined))), validator: (v) => (v == null || v.length < 6) ? 'Password must be at least 6 characters' : null),
      if (_register) ...[
        const SizedBox(height: 12),
        TextFormField(controller: _confirm, obscureText: _hide, decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_reset_outlined)), validator: (v) => v != _password.text ? 'Passwords do not match' : null),
        CheckboxListTile(contentPadding: EdgeInsets.zero, value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false), controlAffinity: ListTileControlAffinity.leading, title: const Text('I agree to the Terms & Conditions and Privacy Policy', style: TextStyle(fontSize: 12))),
        TextButton(onPressed: () => showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Terms & Conditions'), content: const SingleChildScrollView(child: Text('Sarkari Jobs is an independent information service and is not affiliated with any government body. Job notices are sourced from public official websites. Users must verify eligibility, dates, fees and application instructions from the original notification. The app does not guarantee recruitment, vacancy availability or selection and does not submit applications on a user’s behalf. Users must provide accurate account details and keep login credentials confidential. Use of the service is subject to applicable laws.')), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])), child: const Text('Read Terms & Conditions')),
      ],
      if (!_register) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: cs.error))),
      const SizedBox(height: 8),
      FilledButton(onPressed: _busy ? null : _submit, child: Padding(padding: const EdgeInsets.all(14), child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_register ? 'Create account' : 'Sign in'))),
      TextButton(onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }), child: Text(_register ? 'Already have an account? Sign in' : 'New here? Create account')),
      if (!AuthService.configured) const Text('Account services need Firebase setup before sign-in can work.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.orange)),
    ]))))));
  }
}

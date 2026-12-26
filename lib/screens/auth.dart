import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/validators.dart';
import '../providers/state.dart';
import '../widgets/brand.dart';

class SignIn extends StatefulWidget {
  const SignIn({super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final form = GlobalKey<FormState>();
  final phone = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  bool register = false, hidden = true;
  @override
  void dispose() {
    phone.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  void send() {
    if (!form.currentState!.validate()) return;
    final s = context.read<Session>();
    final n = name.text, p = phone.text, pw = password.text;
    FocusScope.of(context).unfocus();
    s.perform(() => register ? s.repo.register(n, p, pw) : s.repo.login(p, pw));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Mark(),
                  const SizedBox(height: 42),
                  const Text(
                    'Ачаагаа нэг дор\nхянаарай.',
                    style: TextStyle(
                      fontSize: 32,
                      height: 1.13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            register ? 'Бүртгэл үүсгэх' : 'Нэвтрэх',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 20),
                          if (register) ...[
                            TextFormField(
                              key: const Key('name'),
                              controller: name,
                              validator: Validators.requiredText,
                              maxLength: 60,
                              decoration: const InputDecoration(
                                labelText: 'Таны нэр',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          TextFormField(
                            key: const Key('phone'),
                            controller: phone,
                            validator: Validators.phone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Утасны дугаар',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const Key('password'),
                            controller: password,
                            validator: Validators.password,
                            obscureText: hidden,
                            autocorrect: false,
                            onFieldSubmitted: (_) => send(),
                            decoration: InputDecoration(
                              labelText: 'Нууц үг',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: 'Нууц үг харуулах',
                                onPressed: () =>
                                    setState(() => hidden = !hidden),
                                icon: Icon(
                                  hidden
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          if (s.error != null) Problem(s.error!),
                          const SizedBox(height: 20),
                          FilledButton(
                            key: const Key('submit'),
                            onPressed: s.busy ? null : send,
                            child: Text(
                              s.busy
                                  ? 'Түр хүлээнэ үү…'
                                  : register
                                  ? 'Бүртгүүлэх'
                                  : 'Нэвтрэх',
                            ),
                          ),
                          TextButton(
                            key: const Key('switch'),
                            onPressed: s.busy
                                ? null
                                : () => setState(() {
                                    register = !register;
                                    hidden = true;
                                    s.error = null;
                                    form.currentState?.reset();
                                    password.clear();
                                  }),
                            child: Text(
                              register
                                  ? 'Бүртгэлтэй бол нэвтрэх'
                                  : 'Шинээр бүртгүүлэх',
                            ),
                          ),
                        ],
                      ),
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

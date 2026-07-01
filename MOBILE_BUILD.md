# Builds mobile

Identificadores nativos:

- Android applicationId: `com.mercadonapalma.app`
- iOS bundle identifier: `com.mercadonapalma.app`

## Ambientes

Desenvolvimento no emulador Android:

```bash
flutter run --dart-define-from-file=config/development.json
```

`10.0.2.2` aponta para a máquina host no emulador Android. Em aparelho físico,
crie um arquivo local equivalente com o IP acessível pela rede ou uma URL HTTPS.

Para homologação e produção, copie o respectivo arquivo `.example.json`, informe
a URL HTTPS real e não versione credenciais. Builds que usem `APP_ENV` diferente
de `development` rejeitam URLs sem HTTPS. Builds mobile também rejeitam
`localhost`, `127.0.0.1` e `::1`.

```bash
flutter build appbundle --release \
  --dart-define-from-file=config/production.json

flutter build ios --release --no-codesign \
  --dart-define-from-file=config/production.json
```

## Assinatura

A assinatura final Android/iOS não está configurada. Antes de publicar, configure
keystore Android e equipe/certificados Apple fora do repositório.

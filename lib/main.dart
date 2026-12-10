
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
(Observação: Você NÃO precisa criar pastas android/, ícones ou Gradle manualmente! O robô que criei abaixo gera toda a estrutura Android completa sozinho antes de compilar!)

PASSO 3: Colar o Robô Gerador de .APK (O Segredo!)
Agora vamos criar o arquivo que manda o servidor do GitHub construir o CortePro.apk pra você:

No seu repositório do GitHub, toque em Add file -> Create new file.
Na caixa do nome do arquivo, digite exatamente isto (com o ponto na frente mesmo):
.github/workflows/gerar_apk.yml
Cole todo o código do robô abaixo dentro dele:
YAML

name: Gerar CortePro APK

on:
  push:
    branches: [ "main", "master" ]
  workflow_dispatch:

jobs:
  compilar-apk:
    runs-on: ubuntu-latest

    steps:
      - name: 1. Baixar nossos arquivos do CortePro
        uses: actions/checkout@v4

      - name: 2. Configurar Java 17 para Android
        uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '17'

      - name: 3. Instalar Flutter Estável
        uses: subosito/flutter-action@v2
        with:
          channel: 'stable'

      - name: 4. Gerar estrutura Android completa automaticamente
        run: |
          mkdir -p backup_cortepro
          cp pubspec.yaml backup_cortepro/
          cp -r lib backup_cortepro/
          flutter create --org com.cortepro.app --project-name corte_pro --platforms android .
          cp backup_cortepro/pubspec.yaml ./pubspec.yaml
          cp -r backup_cortepro/lib/* ./lib/
          rm -rf backup_cortepro test/widget_test.dart

      - name: 5. Configurar AndroidManifest (Nome CortePro + Permissoes Galeria) e minSdk 24
        run: |
          cat << 'EOF' > android/app/src/main/AndroidManifest.xml
          <manifest xmlns:android="http://schemas.android.com/apk/res/android">
              <uses-permission android:name="android.permission.INTERNET"/>
              <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>
              <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>
              <uses-permission android:name="android.permission.READ_MEDIA_VIDEO"/>

              <application
                  android:label="CortePro"
                  android:name="${applicationName}"
                  android:icon="@mipmap/ic_launcher"
                  android:requestLegacyExternalStorage="true">
                  <activity
                      android:name=".MainActivity"
                      android:exported="true"
                      android:launchMode="singleTop"
                      android:taskAffinity=""
                      android:theme="@style/LaunchTheme"
                      android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
                      android:hardwareAccelerated="true"
                      android:windowSoftInputMode="adjustResize">
                      <meta-data
                        android:name="io.flutter.embedding.android.NormalTheme"
                        android:resource="@style/NormalTheme"
                        />
                      <intent-filter>
                          <action android:name="android.intent.action.MAIN"/>
                          <category android:name="android.intent.category.LAUNCHER"/>
                      </intent-filter>
                  </activity>
                  <meta-data
                      android:name="flutterEmbedding"
                      android:value="2" />
              </application>
          </manifest>
          EOF

          # Garante minSdk = 24 exigido pelo motor de vídeo FFmpeg (compatível com build.gradle e build.gradle.kts)
          if [ -f android/app/build.gradle.kts ]; then
            sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 24/g' android/app/build.gradle.kts
          fi
          if [ -f android/app/build.gradle ]; then
            sed -i 's/minSdk flutter.minSdkVersion/minSdk 24/g' android/app/build.gradle
            sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 24/g' android/app/build.gradle
          fi

      - name: 6. Baixar bibliotecas e Compilar o CortePro.apk
        run: |
          flutter pub get
          flutter build apk --release --no-tree-shake-icons
          cp build/app/outputs/flutter-apk/app-release.apk CortePro.apk

      - name: 7. Disponibilizar CortePro.apk para Download no Celular
        uses: actions/upload-artifact@v4
        with:
          name: CortePro-APK-Instalador
          path: CortePro.apk

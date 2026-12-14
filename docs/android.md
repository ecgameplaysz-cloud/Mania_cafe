# Android

O projeto está configurado em paisagem, com viewport de referência 1280 × 720,
estiramento `canvas_items`, renderizador Compatibility e entrada por toque.
O preset de exportação usa o identificador `com.aurora.cafeteria`.

Para criar e instalar um APK debug:

1. Abra `project.godot` no Godot 4.7.2 e instale os templates de exportação
   correspondentes pelo editor.
2. Configure Android SDK e JDK em **Editor > Editor Settings > Export > Android**.
3. Exporte o preset **Android** como APK debug e instale-o no dispositivo
   (ou use `adb install`).

O workflow de CI gera um APK debug como artefato quando a exportação Android é
suportada pelo ambiente. Nenhum APK foi instalado ou executado em um dispositivo
como parte desta entrega.

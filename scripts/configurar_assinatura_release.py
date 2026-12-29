"""Configura a assinatura no projeto Android gerado pelo bootstrap.

Somente o caminho e a senha vindos do ambiente do runner são usados; o
arquivo privado e a senha não são incorporados ao Gradle nem ao repositório.
"""
from pathlib import Path

p = Path("android/app/build.gradle.kts")
s = p.read_text()
marker = '    // Assinatura Cotidia release (ambiente do CI).'
if marker in s:
    raise SystemExit("O Gradle já foi configurado para assinatura.")
old = 'signingConfig = signingConfigs.getByName("debug")'
if s.count(old) != 1 or s.count("    buildTypes {") != 1:
    raise SystemExit("Template Flutter inesperado: revise build.gradle.kts.")
config = marker + """
    signingConfigs {
        create("cotidiaRelease") {
            storeFile = file(System.getenv("COTIDIA_RELEASE_KEYSTORE")
                ?: error("COTIDIA_RELEASE_KEYSTORE ausente"))
            storeType = "PKCS12"
            storePassword = System.getenv("COTIDIA_TEST_PASSWORD")
                ?: error("COTIDIA_TEST_PASSWORD ausente")
            keyAlias = "cotidia-test"
            keyPassword = System.getenv("COTIDIA_TEST_PASSWORD")
                ?: error("COTIDIA_TEST_PASSWORD ausente")
        }
    }

"""
s = s.replace("    buildTypes {", config + "    buildTypes {", 1)
s = s.replace(old, 'signingConfig = signingConfigs.getByName("cotidiaRelease")')
p.write_text(s)

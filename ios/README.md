# LAP-3D iOS — protótipo nativo

Este protótipo SwiftUI reutiliza a interface e o motor de navegação web do LAP v44. Core Location fornece posições de alta precisão diretamente ao filtro de GPS existente. Nenhuma credencial é necessária no código. Não coleta localização em segundo plano nem mantém histórico.

## Compilar (pendente de validação em macOS)
1. Em um Mac com Xcode e XcodeGen, execute `cd ios && xcodegen generate`.
2. Abra LAP3D.xcodeproj. Selecione o time Apple Developer e ajuste o identificador do pacote se necessário.
3. Compile e rode em um iPhone físico, usando a localização precisa. Teste como passageiro.
4. Teste autorização, suspensão, retorno ao primeiro plano, ausência de GPS, voz, desvio, curvas e consumo de bateria.

O protótipo ainda não foi compilado, assinado, enviado ao TestFlight ou aprovado pela App Store. Não habilitar localização em segundo plano antes dos testes e da revisão de privacidade/bateria. A interface depende da publicação web e de conexão com os serviços de mapa e rota públicos. O identificador acima é provisório. Não iniciar serviços pagos sem aprovação.

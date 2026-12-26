<h1 align="center"><img src="../assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Licença"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Mac-lightgrey?style=flat" alt="Plataformas: Windows e Mac">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Última versão"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Downloads"></a>
</p>

<p align="center">
  <a href="../README.md">English</a> &middot;
  <a href="README.es.md">Español</a> &middot;
  <a href="README.fr.md">Français</a> &middot;
  <a href="README.de.md">Deutsch</a> &middot;
  <b>Português</b>
</p>

<p align="center">
  Ditado grátis e de código aberto para Windows e Mac.<br>
  Transforme ideias soltas em texto limpo, em qualquer app.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Baixar</a> &middot;
  <a href="../CHANGELOG.md">Novidades</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Problemas</a>
</p>

---

O Ramble transforma sua voz em texto limpo em qualquer app. Aperte um atalho, fale, e suas palavras aparecem no cursor, sem os “ãh” e sem as mudanças de ideia. Escolha entre texto organizado ou palavra por palavra. Ele funciona com a sua própria chave grátis da Groq, sem conta com a gente, sem assinatura e sem telemetria, e é totalmente de código aberto.

## Baixar

Cole isto no **PowerShell** para instalar o Ramble ou atualizar:

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Ou abra você mesmo o [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe). Se o Windows avisar que ele não é assinado, escolha **Mais informações** e depois **Executar assim mesmo**.

Você precisa do Windows 10 ou 11 de 64 bits, um microfone e uma chave grátis da [Groq](https://groq.com). A configuração mostra como conseguir.

**Mac:** baixe o [`Ramble-Mac.zip`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip), abra e mova o Ramble para Aplicativos. Você precisa do macOS 15 ou mais recente. Veja como abrir pela primeira vez, e os atalhos, no [guia do Mac](../mac/README.md) (em inglês).

## Recursos

- **Modo Ramble:** transforma ideias soltas em algo organizado (Ctrl + Win)
- **Modo Palavra por palavra:** digita exatamente o que você diz, sem os “ãh”, em inglês (Alt + Win)
- **Modo Traduzir:** fale em um idioma e digite em outro, entre cerca de 30 (Ctrl + Alt + T)
- **Estilos:** com o formato como falado, ou de e-mail, mensagem, prompt de IA ou notas. Aperte Tab enquanto fala para trocar
- **Tons:** nenhum, que mantém o seu jeito de dizer, ou profissional, amigável ou conciso, em qualquer estilo. Aperte Shift + Tab para trocar
- **Gravações longas:** fale por até uma hora, salvo a cada 10 minutos
- **Histórico:** copie qualquer coisa que já ditou
- **Dicionário:** nomes e termos escritos do seu jeito
- **Atalhos personalizados:** mude qualquer um em Configurações, em Atalhos
- **Seu idioma:** o app em English, Español, Français, Deutsch ou Português
- **Controles rápidos:** Esc cancela e Ctrl + Alt + R abre o Ramble

## Limites grátis

| | Grátis com a sua própria chave da Groq |
| --- | --- |
| Por hora | 1 hora de fala |
| Por dia | 4 horas de fala, 200 gravações, 300 usos de retoques com IA |

Cada 10 minutos de uma gravação longa contam como uma. A página **Limites** mostra o que resta. [A Groq define esses limites](https://console.groq.com/docs/rate-limits) e pode mudá-los.

### Comparação com outros planos grátis

| Plano grátis | Ramble | Wispr Flow | Typeless |
| --- | --- | --- | --- |
| Palavras por semana | Cerca de 40.000 | [5.000 no computador](https://docs.wisprflow.ai/articles/4760791189), com aviso a partir de 2.000 | [Não divulgado](https://www.typeless.com/pricing), [segundo relatos, 2.000](https://www.getvoibe.com/resources/typeless-pricing/) |
| Palavras ilimitadas | Não oferece | [A partir de US$ 12 por mês](https://wisprflow.ai/pricing) | [A partir de US$ 12 por mês](https://www.typeless.com/pricing) |
| Funciona em | Windows, Mac | Computadores e celulares | Computadores e celulares |
| Código aberto | Sim | Não | Não |

O número do Ramble é uma estimativa nossa: 200 gravações por dia com cerca de 30 palavras. O seu vai variar, e gravações mais longas rendem mais. A Groq conta por dia, então o que você não usa não acumula. Preços no pagamento anual. Verificado em 25 de dezembro de 2026; tudo isso pode mudar.

## Privacidade

- O Ramble só ouve enquanto você dita.
- Seu áudio, o texto dele e as palavras do seu dicionário vão para a [Groq](https://console.groq.com/docs/your-data), e para mais nenhum lugar.
- Sua chave e seu histórico ficam no seu computador, criptografados. Configurações, contagem de uso e dicionário são texto simples.
- Uma vez por dia, o Ramble pergunta ao GitHub o número da versão mais recente, sem chave nem identificador. Você pode desativar **Procurar atualizações** nas Configurações.
- As gravações são apagadas depois de transcritas. Se uma falhar, ela é guardada sem criptografia para você recuperar pelo ícone ao lado do relógio.

## Compilar

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

Não há nada para instalar: ele usa o compilador que vem com o Windows.

## Contribuir

Faça um fork, crie um branch e abra um pull request. Veja [CONTRIBUTING.md](../CONTRIBUTING.md) (em inglês).

## Licença

[MIT](../LICENSE). Sem ligação com Groq, Wispr Flow ou Typeless.

## Agradecimentos

- [OpenAI Whisper](https://github.com/openai/whisper), [Qwen](https://github.com/QwenLM) e [GPT-OSS](https://github.com/openai/gpt-oss): os modelos que transcrevem e organizam suas palavras
- [Groq](https://groq.com): roda eles de graça
- [Geom](https://github.com/ThanosPoulakidas/Geom): a fonte do logotipo

#####################################################################
#  URNA ELEITORAL - MIPS Assembly para o simulador MARS (v4.5)
#  Conversao do programa C "urna.c" (urna de votacao com boletim.txt)
#
#  Estrutura Candidato (68 bytes, words alinhados em multiplos de 4):
#      Numero (word) @ 0
#      Votos  (word) @ 4
#      Nome[30]      @ 8
#      Partido[30]   @ 38
#
#  Como executar no MARS (interface grafica):
#    1. O arquivo "boletim.txt" (gerado pelo cadastro de candidatos)
#       precisa estar acessivel pelo MARS. Se o MARS nao encontrar o
#       arquivo, use o caminho completo em fn_boletim (abaixo) ou
#       deixe o boletim.txt no mesmo diretorio do projeto MARS.
#    2. Abra este arquivo no MARS, monte (F3) e execute (F4).
#    3. Digite os codigos no painel "Run I/O":
#         codigo >= 1  -> voto no candidato com esse codigo
#         codigo == 0  -> voto em branco
#         codigo == -1 -> encerra a votacao
#         qualquer outro negativo -> voto nulo
#
#  Syscalls MARS utilizadas: 1 (print int), 4 (print string),
#  5 (read int), 10 (exit), 13 (fopen), 14 (fread), 15 (fwrite),
#  16 (fclose), 17 (exit2 - codigo de retorno do programa).
#####################################################################

# ----- constantes -----
.eqv NUMERO       0          # deslocamento do campo Numero no Candidato
.eqv VOTOS        4          # deslocamento do campo Votos
.eqv NOME         8          # deslocamento do campo Nome (30 bytes)
.eqv PARTIDO      38         # deslocamento do campo Partido (30 bytes)
.eqv TAM_CAND     68         # tamanho do Candidato (multiplo de 4)
.eqv MAX_CAND     100        # capacidade da lista (igual ao C)
.eqv TAM_ARQBUF   16384      # buffer do arquivo boletim.txt
.eqv TAM_LINHA    160        # buffer para montar linhas de saida

.eqv CH_NL        10         # '\n'
.eqv CH_SP        32         # ' '
.eqv CH_PV        59         # ';'
.eqv CH_BARRA     124        # '|'

# ----- dados -----
.data
fn_boletim:  .asciiz "boletim.txt"

# mensagens (identicas as do programa C, sem acentos)
msg_erro_abrir:    .asciiz "Erro ao abrir boletim.txt\n"
msg_erro_sem_arq:  .asciiz "Erro: boletim.txt nao encontrado. Execute primeiro o cadastro de candidatos.\n"
msg_inicializada:  .asciiz "Urna inicializada com "
msg_cand:          .asciiz " candidato(s). Brancos: "
msg_barra:         .asciiz " | Nulos: "
msg_nl:            .asciiz "\n"
msg_votacao:       .asciiz "\n===== VOTACAO =====\n"
msg_instrucao:     .asciiz "Digite o codigo do candidato (0 = branco, -1 = encerrar).\n"
msg_voto:          .asciiz "\nVoto: "
msg_encerrada:     .asciiz "Votacao encerrada.\n"
msg_branco:        .asciiz "Voto BRANCO registrado.\n"
msg_nulo:          .asciiz "Voto NULO registrado.\n"
msg_voto_para:     .asciiz "Voto para "
msg_par_abre:      .asciiz " ("
msg_fecha:         .asciiz ").\n"
msg_resultado:     .asciiz "\n===== RESULTADO =====\n"
msg_final:         .asciiz "Brancos: "

# textos usados na montagem do cabecalho da tabela
s_numero:   .asciiz "Numero"
s_nome:     .asciiz "Nome"
s_partido:  .asciiz "Partido"
s_votos:    .asciiz "Votos"

# prefixos das linhas de totais do boletim
s_brancos:  .asciiz "BRANCOS;"
s_nulos:    .asciiz "NULOS;"
s_pv:       .asciiz ";"

# variaveis globais (no C eram locais de main; aqui em .data
# para serem acessiveis as rotinas de parse e gravacao)
qtd_w:      .word 0            # quantidade de candidatos carregados
brancos_w:  .word 0            # total de votos em branco
nulos_w:    .word 0            # total de votos nulos

# areas de trabalho
lista:      .space 6800        # MAX_CAND * TAM_CAND = 100 * 68
arqbuf:     .space 16385       # conteudo do boletim.txt + terminador
linhabuf:   .space 160         # linha montada antes de imprimir/gravar
itoabuf:    .space 16          # rasco para conversao int -> texto

#####################################################################
#  Helpers de conversao e copia de strings
#####################################################################

.text
.globl main

# -------------------------------------------------------------------
# atoi: converte texto em int (equivale ao sscanf "%d")
#   entrada: $a0 = ponteiro para o texto
#   saida:   $v0 = valor convertido (0 se nao houver digitos)
#            $v1 = ponteiro apos os caracteres lidos
#                  (igual a $a0 se nenhum digito foi consumido -> falha)
#   detalhes: pula espacos/tabs, aceita sinal '+'/'-'; nao altera $a0
# -------------------------------------------------------------------
atoi:
    move   $t0, $a0             # cursor de leitura
    li     $v0, 0               # valor acumulado
    li     $t4, 1               # sinal (1 = positivo, -1 = negativo)
    li     $t5, 0               # quantidade de digitos lidos
atoi_espacos:                   # pula espacos em branco
    lb     $t1, 0($t0)
    li     $t2, CH_SP
    beq    $t1, $t2, atoi_pula
    li     $t2, 9               # '\t'
    beq    $t1, $t2, atoi_pula
    j      atoi_sinal
atoi_pula:
    addiu  $t0, $t0, 1
    j      atoi_espacos
atoi_sinal:                     # sinal opcional
    li     $t2, '-'
    bne    $t1, $t2, atoi_mais
    li     $t4, -1
    addiu  $t0, $t0, 1
    lb     $t1, 0($t0)
    j      atoi_digitos
atoi_mais:
    li     $t2, '+'
    bne    $t1, $t2, atoi_digitos
    addiu  $t0, $t0, 1
    lb     $t1, 0($t0)
atoi_digitos:                   # consome sequencia de digitos
    li     $t2, '0'
    blt    $t1, $t2, atoi_fim
    li     $t2, '9'
    bgt    $t1, $t2, atoi_fim
    li     $t3, 10
    mult   $v0, $t3             # valor = valor*10 + (dig - '0')
    mflo   $v0
    li     $t2, '0'
    subu   $t2, $t1, $t2
    addu   $v0, $v0, $t2
    addiu  $t5, $t5, 1
    addiu  $t0, $t0, 1
    lb     $t1, 0($t0)
    j      atoi_digitos
atoi_fim:
    bnez   $t5, atoi_ok         # nenhum digito -> falha (sem avanco)
    move   $v1, $a0
    jr     $ra
atoi_ok:
    move   $v1, $t0
    bgtz   $t4, atoi_ret
    subu   $v0, $zero, $v0      # aplica o sinal negativo
atoi_ret:
    jr     $ra

# -------------------------------------------------------------------
# append_str: acrescenta string ao buffer
#   entrada: $a0 = destino, $a1 = fonte (terminada em '\0')
#   saida:   $v0 = destino apos a copia
# -------------------------------------------------------------------
append_str:
    move   $t0, $a0
    move   $t1, $a1
as_loop:
    lb     $t2, 0($t1)
    beqz   $t2, as_fim
    sb     $t2, 0($t0)
    addiu  $t0, $t0, 1
    addiu  $t1, $t1, 1
    j      as_loop
as_fim:
    move   $v0, $t0
    jr     $ra

# -------------------------------------------------------------------
# append_int: acrescenta o valor em decimal ao buffer (como printf %d)
#   entrada: $a0 = destino, $a1 = valor
#   saida:   $v0 = destino apos os digitos
# -------------------------------------------------------------------
append_int:
    move   $t0, $a0
    move   $t1, $a1
    bgez   $t1, ai_pos
    li     $t2, '-'
    sb     $t2, 0($t0)          # sinal negativo
    addiu  $t0, $t0, 1
    subu   $t1, $zero, $t1
ai_pos:
    la     $t5, itoabuf
    li     $t4, 0               # quantidade de digitos
    li     $t3, 10
ai_div:                         # extrai os digitos (do menos significativo)
    div    $t1, $t3
    mfhi   $t2                  # resto = digito
    mflo   $t1                  # quociente
    addiu  $t2, $t2, 48         # '0'
    addu   $t6, $t5, $t4
    sb     $t2, 0($t6)
    addiu  $t4, $t4, 1
    beqz   $t1, ai_write
    j      ai_div
ai_write:                       # copia para o destino na ordem certa
    addu   $t6, $t5, $t4
    addiu  $t6, $t6, -1         # ultimo digitado = mais significativo
ai_copy:
    lb     $t2, 0($t6)
    sb     $t2, 0($t0)
    addiu  $t0, $t0, 1
    addiu  $t6, $t6, -1
    addiu  $t4, $t4, -1
    bgtz   $t4, ai_copy
    move   $v0, $t0
    jr     $ra

# -------------------------------------------------------------------
# append_str_pad: acrescenta string alinhada a esquerda (printf %-Ns)
#   entrada: $a0 = destino, $a1 = fonte, $a2 = largura minima
#   saida:   $v0 = destino apos a copia + preenchimento
# -------------------------------------------------------------------
append_str_pad:
    move   $t0, $a0
    move   $t1, $a1
    li     $t3, 0               # tamanho da string
asp_copy:
    lb     $t2, 0($t1)
    beqz   $t2, asp_pad
    sb     $t2, 0($t0)
    addiu  $t0, $t0, 1
    addiu  $t1, $t1, 1
    addiu  $t3, $t3, 1
    j      asp_copy
asp_pad:                        # completa com espacos se ficou curta
    subu   $t2, $a2, $t3
    blez   $t2, asp_fim
asp_pad_loop:
    li     $t4, CH_SP
    sb     $t4, 0($t0)
    addiu  $t0, $t0, 1
    addiu  $t2, $t2, -1
    bgtz   $t2, asp_pad_loop
asp_fim:
    move   $v0, $t0
    jr     $ra

# -------------------------------------------------------------------
# append_int_pad: acrescenta int alinhado a esquerda (printf %-Nd)
#   entrada: $a0 = destino, $a1 = valor, $a2 = largura minima
#   saida:   $v0 = destino apos os digitos + preenchimento
# -------------------------------------------------------------------
append_int_pad:
    addiu  $sp, $sp, -8
    sw     $ra, 4($sp)
    sw     $s0, 0($sp)
    move   $s0, $a0             # inicio (para calcular o tamanho escrito)
    jal    append_int
    subu   $t0, $v0, $s0        # digitos escritos
    subu   $t2, $a2, $t0        # espacos que faltam
    blez   $t2, aip_fim
aip_loop:
    li     $t1, CH_SP
    sb     $t1, 0($v0)
    addiu  $v0, $v0, 1
    addiu  $t2, $t2, -1
    bgtz   $t2, aip_loop
aip_fim:
    lw     $s0, 0($sp)
    lw     $ra, 4($sp)
    addiu  $sp, $sp, 8
    jr     $ra

# -------------------------------------------------------------------
# copy_delim: copia ate encontrar delimitador (equivale ao %29[^;])
#   entrada: $a0 = fonte, $a1 = destino, $a2 = delimitador,
#            $a3 = tamanho maximo do destino (inclui o '\0')
#   saida:   $v0 = fonte parada no delimitador ou no '\0'
#            $v1 = quantidade de bytes copiados
# -------------------------------------------------------------------
copy_delim:
    move   $t0, $a0
    move   $t1, $a1
    li     $t3, 0
cd_loop:
    lb     $t2, 0($t0)
    beqz   $t2, cd_fim
    beq    $t2, $a2, cd_fim
    addiu  $t4, $a3, -1         # no maximo a3-1 caracteres + '\0'
    bge    $t3, $t4, cd_fim
    sb     $t2, 0($t1)
    addiu  $t1, $t1, 1
    addiu  $t0, $t0, 1
    addiu  $t3, $t3, 1
    j      cd_loop
cd_fim:
    sb     $zero, 0($t1)        # sempre termina o destino
    move   $v0, $t0
    move   $v1, $t3
    jr     $ra

#####################################################################
#  Rotinas do programa (equivalentes as funcoes do C)
#####################################################################

# -------------------------------------------------------------------
# addVoto: equivale a addVoto(codigo, List, qtd) do C
#   entrada: $a0 = codigo do candidato
#   saida:   $v0 = indice do candidato na lista (ou -1 se nulo)
#   efeito:  incrementa Votos do candidato encontrado
# -------------------------------------------------------------------
add_voto:
    li     $t0, 0               # i
    la     $t1, lista           # &lista[0]
    lw     $t4, qtd_w
    blez   $t4, av_nao
av_loop:
    lw     $t2, NUMERO($t1)
    bne    $t2, $a0, av_next
    lw     $t3, VOTOS($t1)
    addiu  $t3, $t3, 1
    sw     $t3, VOTOS($t1)
    move   $v0, $t0             # achou: retorna o indice
    jr     $ra
av_next:
    addiu  $t0, $t0, 1
    addiu  $t1, $t1, TAM_CAND
    blt    $t0, $t4, av_loop
av_nao:
    li     $v0, -1              # nao achou: voto nulo
    jr     $ra

# -------------------------------------------------------------------
# cand_para_linha: monta "numero;nome;partido;votos\n" no linhabuf
#   entrada: $a0 = destino, $a1 = endereco do Candidato
#   saida:   $v0 = destino apos a linha (sem terminador)
# -------------------------------------------------------------------
cand_para_linha:
    addiu  $sp, $sp, -8
    sw     $ra, 4($sp)
    move   $t7, $a1             # &candidato
    lw     $a1, NUMERO($t7)
    jal    append_int           # numero
    move   $a0, $v0
    la     $a1, s_pv
    jal    append_str           # ';'
    move   $a0, $v0
    addiu  $a1, $t7, NOME
    jal    append_str           # nome
    move   $a0, $v0
    la     $a1, s_pv
    jal    append_str           # ';'
    move   $a0, $v0
    addiu  $a1, $t7, PARTIDO
    jal    append_str           # partido
    move   $a0, $v0
    la     $a1, s_pv
    jal    append_str           # ';'
    move   $a0, $v0
    lw     $a1, VOTOS($t7)
    jal    append_int           # votos
    li     $t0, CH_NL
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    lw     $ra, 4($sp)
    addiu  $sp, $sp, 8
    jr     $ra

# -------------------------------------------------------------------
# cand_para_linha_tab: monta a linha da tabela final no linhabuf
#   com o formato do C: "%-8d %-30s %-30s %d\n"
#   entrada: $a0 = destino, $a1 = endereco do Candidato
#   saida:   $v0 = destino apos a linha
# -------------------------------------------------------------------
cand_para_linha_tab:
    addiu  $sp, $sp, -8
    sw     $ra, 4($sp)
    move   $t7, $a1             # &candidato
    lw     $a1, NUMERO($t7)
    li     $a2, 8
    jal    append_int_pad       # "%-8d"
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    addiu  $a1, $t7, NOME
    li     $a2, 30
    jal    append_str_pad       # "%-30s"
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    addiu  $a1, $t7, PARTIDO
    li     $a2, 30
    jal    append_str_pad       # "%-30s"
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    lw     $a1, VOTOS($t7)
    jal    append_int           # "%d"
    li     $t0, CH_NL
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    lw     $ra, 4($sp)
    addiu  $sp, $sp, 8
    jr     $ra

# -------------------------------------------------------------------
# grava: escreve no arquivo o trecho montado no buffer
#   entrada: $a0 = descritor, $a1 = buffer, $a2 = fim do trecho
# -------------------------------------------------------------------
grava:
    subu   $a2, $a2, $a1        # tamanho = fim - inicio
    li     $v0, 15              # syscall write
    syscall
    jr     $ra

# -------------------------------------------------------------------
# salvarBoletim: regrava o boletim.txt inteiro ("w" do C)
#   le qtd_w, brancos_w, nulos_w e lista direto das variaveis globais
#   formato: "numero;nome;partido;votos\n" por candidato e
#            "BRANCOS;n\n" / "NULOS;n\n" nas duas ultimas linhas
# -------------------------------------------------------------------
salvar_boletim:
    addiu  $sp, $sp, -16
    sw     $ra, 12($sp)
    sw     $s0, 8($sp)          # descritor do arquivo
    sw     $s1, 4($sp)          # i
    sw     $s2, 0($sp)          # base da lista
    # abre boletim.txt para escrita (cria/trunca = "w")
    li     $v0, 13
    la     $a0, fn_boletim
    li     $a1, 1
    li     $a2, 0
    syscall
    bltz   $v0, sb_erro
    move   $s0, $v0
    lw     $t0, qtd_w
    beqz   $t0, sb_totais
    la     $s2, lista
    li     $s1, 0
sb_loop:                         # grava a linha de cada candidato
    li     $t2, TAM_CAND
    mult   $s1, $t2
    mflo   $t1
    addu   $a1, $s2, $t1        # &lista[i]
    la     $a0, linhabuf
    jal    cand_para_linha
    move   $a2, $v0             # fim do trecho
    move   $a0, $s0
    la     $a1, linhabuf
    jal    grava
    addiu  $s1, $s1, 1
    lw     $t0, qtd_w
    blt    $s1, $t0, sb_loop
sb_totais:                       # grava as linhas de totais
    la     $a0, linhabuf
    la     $a1, s_brancos
    jal    append_str
    move   $a0, $v0
    lw     $a1, brancos_w
    jal    append_int
    li     $t0, CH_NL
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a2, $v0
    move   $a0, $s0
    la     $a1, linhabuf
    jal    grava
    la     $a0, linhabuf
    la     $a1, s_nulos
    jal    append_str
    move   $a0, $v0
    lw     $a1, nulos_w
    jal    append_int
    li     $t0, CH_NL
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a2, $v0
    move   $a0, $s0
    la     $a1, linhabuf
    jal    grava
    li     $v0, 16              # fclose
    move   $a0, $s0
    syscall
    j      sb_fim
sb_erro:
    li     $v0, 4
    la     $a0, msg_erro_abrir
    syscall
sb_fim:
    lw     $s2, 0($sp)
    lw     $s1, 4($sp)
    lw     $s0, 8($sp)
    lw     $ra, 12($sp)
    addiu  $sp, $sp, 16
    jr     $ra

# -------------------------------------------------------------------
# classificar_linha: decide o tipo da linha lida do boletim
#   entrada: $a0 = linha terminada em '\0' (sem o '\n')
#   "BRANCOS;..." -> brancos_w = atoi do resto
#   "NULOS;..."   -> nulos_w = atoi do resto
#   demais        -> parse_candidato (linha de candidato)
#   os valores so sao gravados se sscanf conseguisse converter
# -------------------------------------------------------------------
classificar_linha:
    addiu  $sp, $sp, -8
    sw     $ra, 4($sp)
    sw     $s0, 0($sp)
    move   $s0, $a0
    # strncmp(linha, "BRANCOS;", 8) == 0 ?
    la     $t0, s_brancos
    li     $t1, 8
    move   $t2, $s0
cl_cmp_brancos:
    lb     $t3, 0($t0)
    lb     $t4, 0($t2)
    bne    $t3, $t4, cl_nulos
    addiu  $t0, $t0, 1
    addiu  $t2, $t2, 1
    addiu  $t1, $t1, -1
    bgtz   $t1, cl_cmp_brancos
    addiu  $a0, $s0, 8          # atoi(linha + 8)
    jal    atoi
    beq    $v1, $a0, cl_fim     # sem digitos: nao altera brancos
    sw     $v0, brancos_w
    j      cl_fim
cl_nulos:                        # strncmp(linha, "NULOS;", 6) == 0 ?
    la     $t0, s_nulos
    li     $t1, 6
    move   $t2, $s0
cl_cmp_nulos:
    lb     $t3, 0($t0)
    lb     $t4, 0($t2)
    bne    $t3, $t4, cl_candidato
    addiu  $t0, $t0, 1
    addiu  $t2, $t2, 1
    addiu  $t1, $t1, -1
    bgtz   $t1, cl_cmp_nulos
    addiu  $a0, $s0, 6          # atoi(linha + 6)
    jal    atoi
    beq    $v1, $a0, cl_fim     # sem digitos: nao altera nulos
    sw     $v0, nulos_w
    j      cl_fim
cl_candidato:
    move   $a0, $s0
    jal    parse_candidato
cl_fim:
    lw     $s0, 0($sp)
    lw     $ra, 4($sp)
    addiu  $sp, $sp, 8
    jr     $ra

# -------------------------------------------------------------------
# parse_candidato: decodifica "numero;nome;partido;votos"
#   equivale ao sscanf(linha, "%d;%29[^;];%29[^;];%d", ...) == 4
#   entrada: $a0 = linha
#   saida:   $v0 = 1 se a linha virou um candidato (qtd_w incrementado)
# -------------------------------------------------------------------
parse_candidato:
    addiu  $sp, $sp, -16
    sw     $ra, 12($sp)
    sw     $s0, 8($sp)          # linha
    sw     $s1, 4($sp)          # &lista[qtd]
    move   $s0, $a0
    lw     $t0, qtd_w
    li     $t1, TAM_CAND
    mult   $t0, $t1
    mflo   $t2
    la     $t3, lista
    addu   $s1, $t3, $t2        # slot do proximo candidato
    # campo 1: numero (";%" logo apos os digitos)
    move   $a0, $s0
    jal    atoi
    beq    $v1, $a0, pc_falha   # sem digitos
    lb     $t0, 0($v1)
    li     $t1, CH_PV
    bne    $t0, $t1, pc_falha   # nao terminou em ';'
    sw     $v0, NUMERO($s1)
    # campo 2: nome (nao pode ser vazio e precisa terminar em ';')
    addiu  $a0, $v1, 1
    addiu  $a1, $s1, NOME
    li     $a2, CH_PV
    li     $a3, 30
    jal    copy_delim
    beqz   $v1, pc_falha        # nome vazio: sscanf falharia
    lb     $t0, 0($v0)
    beqz   $t0, pc_falha        # linha acabou antes do ';'
    # campo 3: partido (mesmas exigencias)
    addiu  $a0, $v0, 1
    addiu  $a1, $s1, PARTIDO
    li     $a2, CH_PV
    li     $a3, 30
    jal    copy_delim
    beqz   $v1, pc_falha        # partido vazio
    lb     $t0, 0($v0)
    beqz   $t0, pc_falha        # linha acabou antes do ';'
    # campo 4: votos
    addiu  $a0, $v0, 1
    jal    atoi
    beq    $v1, $a0, pc_falha   # votos ausentes
    sw     $v0, VOTOS($s1)
    # sucesso: incrementa qtd (com protecao contra lista cheia)
    lw     $t0, qtd_w
    li     $t1, MAX_CAND
    bge    $t0, $t1, pc_ok
    addiu  $t0, $t0, 1
    sw     $t0, qtd_w
pc_ok:
    li     $v0, 1
    j      pc_fim
pc_falha:
    li     $v0, 0
pc_fim:
    lw     $s1, 4($sp)
    lw     $s0, 8($sp)
    lw     $ra, 12($sp)
    addiu  $sp, $sp, 16
    jr     $ra

#####################################################################
#  main
#  Registradores principais durante a carga: $s0 = ponteiro de linha,
#  $s1 = fim da linha, $s2 = achou '\n'?, $s4 = descritor do arquivo
#####################################################################
main:
    addiu  $sp, $sp, -8
    sw     $ra, 4($sp)
    sw     $s4, 0($sp)
    # inicializa as variaveis (no C ja nascem zeradas)
    sw     $zero, qtd_w
    sw     $zero, brancos_w
    sw     $zero, nulos_w
    # ---- fopen(boletim.txt, "r") ----
    li     $v0, 13
    la     $a0, fn_boletim
    li     $a1, 0               # flags: leitura
    li     $a2, 0
    syscall
    bltz   $v0, erro_sem_arquivo
    move   $s4, $v0
    # ---- le o arquivo inteiro para arqbuf ----
    la     $t0, arqbuf
    li     $t1, TAM_ARQBUF      # espaco restante no buffer
le_mais:
    beqz   $t1, fechar_leitura
    li     $v0, 14              # syscall read
    move   $a0, $s4
    move   $a1, $t0
    move   $a2, $t1
    syscall
    blez   $v0, fechar_leitura  # 0 = fim de arquivo, <0 = erro
    addu   $t0, $t0, $v0
    subu   $t1, $t1, $v0
    j      le_mais
fechar_leitura:
    li     $v0, 16              # fclose
    move   $a0, $s4
    syscall
    sb     $zero, 0($t0)        # termina o conteudo com '\0'
    # ---- processa o arquivo linha a linha (equivale ao fgets) ----
    la     $s0, arqbuf
parse_linhas:
    lb     $t0, 0($s0)
    beqz   $t0, parse_fim
    move   $s1, $s0             # inicio da linha
    li     $s2, 0               # achou '\n'? (ultima linha pode nao ter)
acha_nl:
    lb     $t0, 0($s1)
    beqz   $t0, linha_fim
    li     $t1, CH_NL
    bne    $t0, $t1, acha_nl_avanca
    sb     $zero, 0($s1)        # substitui '\n' por '\0' (strcspn do C)
    li     $s2, 1
    j      linha_fim
acha_nl_avanca:
    addiu  $s1, $s1, 1
    j      acha_nl
linha_fim:
    move   $a0, $s0
    jal    classificar_linha
    beqz   $s2, parse_fim       # terminou no fim do arquivo
    addiu  $s0, $s1, 1          # proxima linha
    j      parse_linhas
parse_fim:
    # ---- printf("Urna inicializada com %d candidato(s). Brancos: %d | Nulos: %d\n") ----
    li     $v0, 4
    la     $a0, msg_inicializada
    syscall
    li     $v0, 1
    lw     $a0, qtd_w
    syscall
    li     $v0, 4
    la     $a0, msg_cand
    syscall
    li     $v0, 1
    lw     $a0, brancos_w
    syscall
    li     $v0, 4
    la     $a0, msg_barra
    syscall
    li     $v0, 1
    lw     $a0, nulos_w
    syscall
    li     $v0, 4
    la     $a0, msg_nl
    syscall
    # ---- zera todos os votos e reinicia os totais ----
    lw     $t0, qtd_w
    beqz   $t0, zerar_ok
    la     $t1, lista
    li     $t2, 0
zerar_loop:
    sw     $zero, VOTOS($t1)
    addiu  $t2, $t2, 1
    addiu  $t1, $t1, TAM_CAND
    blt    $t2, $t0, zerar_loop
zerar_ok:
    sw     $zero, brancos_w
    sw     $zero, nulos_w
    jal    salvar_boletim
    # ---- printf("\n===== VOTACAO =====\n...") ----
    li     $v0, 4
    la     $a0, msg_votacao
    syscall
    li     $v0, 4
    la     $a0, msg_instrucao
    syscall
    # ---- laco de votacao (do { } while codigo != -1) ----
voto_loop:
    li     $v0, 4
    la     $a0, msg_voto
    syscall
    li     $v0, 5               # scanf("%d", &codigo)
    syscall
    move   $t0, $v0             # codigo
    li     $t1, -1
    beq    $t0, $t1, voto_encerra
    bnez   $t0, voto_candidato
    # codigo == 0: voto em branco
    lw     $t1, brancos_w
    addiu  $t1, $t1, 1
    sw     $t1, brancos_w
    li     $v0, 4
    la     $a0, msg_branco
    syscall
    j      voto_salva
voto_candidato:                  # codigo != 0 e != -1
    move   $a0, $t0
    jal    add_voto
    bgez   $v0, voto_ok
    # idx < 0: voto nulo
    lw     $t1, nulos_w
    addiu  $t1, $t1, 1
    sw     $t1, nulos_w
    li     $v0, 4
    la     $a0, msg_nulo
    syscall
    j      voto_salva
voto_ok:                         # imprime "Voto para %s (%s).\n"
    li     $t2, TAM_CAND
    mult   $v0, $t2
    mflo   $t1
    la     $t2, lista
    addu   $t1, $t2, $t1        # &lista[idx]
    li     $v0, 4
    la     $a0, msg_voto_para
    syscall
    li     $v0, 4
    addiu  $a0, $t1, NOME
    syscall
    li     $v0, 4
    la     $a0, msg_par_abre
    syscall
    li     $v0, 4
    addiu  $a0, $t1, PARTIDO
    syscall
    li     $v0, 4
    la     $a0, msg_fecha
    syscall
voto_salva:                      # grava o boletim apos cada voto
    jal    salvar_boletim
    j      voto_loop
voto_encerra:
    li     $v0, 4
    la     $a0, msg_encerrada
    syscall
    # ---- resultado final ----
    li     $v0, 4
    la     $a0, msg_resultado
    syscall
    # cabecalho: printf("%-8s %-30s %-30s %s\n")
    la     $a0, linhabuf
    la     $a1, s_numero
    li     $a2, 8
    jal    append_str_pad
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    la     $a1, s_nome
    li     $a2, 30
    jal    append_str_pad
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    la     $a1, s_partido
    li     $a2, 30
    jal    append_str_pad
    li     $t0, CH_SP
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    move   $a0, $v0
    la     $a1, s_votos
    jal    append_str
    li     $t0, CH_NL
    sb     $t0, 0($v0)
    addiu  $v0, $v0, 1
    sb     $zero, 0($v0)
    li     $v0, 4
    la     $a0, linhabuf
    syscall
    # uma linha por candidato
    lw     $t0, qtd_w
    beqz   $t0, imprime_totais
    li     $s0, 0               # i
    la     $s1, lista           # &lista[i]
res_loop:
    la     $a0, linhabuf
    move   $a1, $s1
    jal    cand_para_linha_tab
    sb     $zero, 0($v0)
    li     $v0, 4
    la     $a0, linhabuf
    syscall
    addiu  $s0, $s0, 1
    addiu  $s1, $s1, TAM_CAND
    lw     $t0, qtd_w
    blt    $s0, $t0, res_loop
imprime_totais:                  # printf("Brancos: %d | Nulos: %d\n")
    li     $v0, 4
    la     $a0, msg_final
    syscall
    li     $v0, 1
    lw     $a0, brancos_w
    syscall
    li     $v0, 4
    la     $a0, msg_barra
    syscall
    li     $v0, 1
    lw     $a0, nulos_w
    syscall
    li     $v0, 4
    la     $a0, msg_nl
    syscall
    li     $v0, 10              # return 0
    syscall

erro_sem_arquivo:                # boletim.txt nao existe: return 1
    li     $v0, 4
    la     $a0, msg_erro_sem_arq
    syscall
    li     $v0, 17              # exit2(1)
    li     $a0, 1
    syscall

.data

# Estrutura do candidato: 88 bytes
.eqv TAM_CANDIDATO 88
.eqv OFFSET_NUMERO 0
.eqv OFFSET_NOME 4
.eqv OFFSET_PARTIDO 54
.eqv OFFSET_VOTOS 84
.eqv MAX_CANDIDATOS 10

candidates: .space 880
qtd_candidatos: .word 0
qtd_eleitores: .word 0
indice_voto: .word 0
votos_brancos: .word 0
votos_nulos: .word 0

arquivo: .asciiz "candidatos.txt"
buffer: .space 2048
num_buffer: .space 16

msg_erro_abertura: .asciiz "Erro ao abrir o arquivo candidatos.txt!\n"
msg_erro_leitura: .asciiz "Erro ao ler o arquivo!\n"
msg_erro_escrita: .asciiz "Erro ao salvar o arquivo!\n"
msg_candidatos: .asciiz "\nCANDIDATOS\n"
msg_numero: .asciiz "\nNumero: "
msg_nome: .asciiz "\nNome: "
msg_partido: .asciiz "\nPartido: "
msg_votos: .asciiz "\nVotos: "
msg_voto: .asciiz "\nDigite o numero do candidato (0 para branco): "
msg_valido: .asciiz "\nVoto registrado!\n"
msg_branco: .asciiz "\nVoto branco registrado!\n"
msg_nulo: .asciiz "\nVoto nulo registrado!\n"
msg_fim: .asciiz "\nVotacao encerrada. Resultado salvo em candidatos.txt\n"

# Textos usados na montagem do arquivo de saida
saida_sep: .asciiz ";"
saida_brancos: .asciiz "00;BRANCOS;"
saida_nulos: .asciiz "NULOS;"
saida_lf: .asciiz "\n"

.text
.globl main

main:
    # Abrir arquivo para leitura
    li $v0, 13
    la $a0, arquivo
    li $a1, 0
    li $a2, 0
    syscall
    bltz $v0, erro_abertura
    move $s0, $v0                 # descritor do arquivo de entrada

    # Ler arquivo para o buffer
    li $v0, 14
    move $a0, $s0
    la $a1, buffer
    li $a2, 2047
    syscall
    bltz $v0, erro_leitura

    la $t0, buffer
    addu $t0, $t0, $v0
    sb $zero, 0($t0)

    # Fechar arquivo de entrada
    li $v0, 16
    move $a0, $s0
    syscall

    la $s1, buffer

    # Primeira linha: quantidade de candidatos
    jal ler_inteiro_linha
    move $s3, $v0
    sw $s3, qtd_candidatos

    # Segunda linha: quantidade de eleitores
    jal ler_inteiro_linha
    sw $v0, qtd_eleitores

    # Validar quantidade maxima suportada pelo vetor
    blez $s3, erro_formato
    li $t0, MAX_CANDIDATOS
    bgt $s3, $t0, erro_formato

    # Ler os candidatos: numero;nome;partido;votos
    li $s4, 0
ler_candidatos:
    bge $s4, $s3, fim_leitura_candidatos

    # Endereco do candidato atual
    li $t0, TAM_CANDIDATO
    mul $t0, $s4, $t0
    la $s2, candidates
    addu $s2, $s2, $t0

    # Numero do candidato
    jal ler_inteiro_campo
    sw $v0, OFFSET_NUMERO($s2)

    # Nome do candidato
    addi $a0, $s2, OFFSET_NOME
    li $a1, 50
    jal ler_texto_campo

    # Partido
    addi $a0, $s2, OFFSET_PARTIDO
    li $a1, 30
    jal ler_texto_campo

    # Quantidade de votos existente no arquivo: consumir o campo.
    # A votacao desta execucao comeca zerada.
    jal ler_inteiro_linha
    sw $zero, OFFSET_VOTOS($s2)

    addi $s4, $s4, 1
    j ler_candidatos

fim_leitura_candidatos:
    # Iniciar contadores da votacao
    sw $zero, indice_voto
    sw $zero, votos_brancos
    sw $zero, votos_nulos

    # Mostrar candidatos antes do primeiro voto
    jal limpar_tela
    jal imprimir_candidatos

laco_votacao:
    lw $t0, indice_voto
    lw $t1, qtd_eleitores
    bge $t0, $t1, fim_votacao

    li $v0, 4
    la $a0, msg_voto
    syscall

    # Ler voto digitado
    li $v0, 5
    syscall
    move $s5, $v0

    # Zero representa voto branco
    beq $s5, $zero, voto_branco

    # Procurar numero digitado no vetor
    li $s4, 0
procurar_candidato:
    bge $s4, $s3, voto_nulo

    li $t0, TAM_CANDIDATO
    mul $t0, $s4, $t0
    la $s2, candidates
    addu $s2, $s2, $t0

    lw $t1, OFFSET_NUMERO($s2)
    beq $s5, $t1, voto_valido

    addi $s4, $s4, 1
    j procurar_candidato

voto_valido:
    lw $t0, OFFSET_VOTOS($s2)
    addi $t0, $t0, 1
    sw $t0, OFFSET_VOTOS($s2)

    li $v0, 4
    la $a0, msg_valido
    syscall
    j registrar_voto

voto_branco:
    lw $t0, votos_brancos
    addi $t0, $t0, 1
    sw $t0, votos_brancos

    li $v0, 4
    la $a0, msg_branco
    syscall
    j registrar_voto

voto_nulo:
    lw $t0, votos_nulos
    addi $t0, $t0, 1
    sw $t0, votos_nulos

    li $v0, 4
    la $a0, msg_nulo
    syscall

registrar_voto:
    lw $t0, indice_voto
    addi $t0, $t0, 1
    sw $t0, indice_voto

    # Limpar e mostrar novamente os candidatos para o proximo eleitor
    jal limpar_tela
    jal imprimir_candidatos
    j laco_votacao

fim_votacao:
    jal salvar_resultado

    li $v0, 4
    la $a0, msg_fim
    syscall
    j finalizar

# ------------------------------------------------------------
# ler_inteiro_linha: le numero ate quebra de linha.
# Retorna o numero em $v0 e avanca $s1 para a proxima linha.
# ------------------------------------------------------------
ler_inteiro_linha:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    li $v0, 0
ler_int_linha_loop:
    lbu $t0, 0($s1)
    beq $t0, 10, ler_int_linha_fim
    beq $t0, 13, ler_int_linha_fim
    beq $t0, $zero, ler_int_linha_fim
    addi $t0, $t0, -48
    li $t1, 10
    mul $v0, $v0, $t1
    addu $v0, $v0, $t0
    addi $s1, $s1, 1
    j ler_int_linha_loop
ler_int_linha_fim:
    # Pular CR/LF (inclusive CRLF)
    jal pular_quebras
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# ------------------------------------------------------------
# ler_inteiro_campo: le numero ate ';' e consome o separador.
# Retorna o numero em $v0.
# ------------------------------------------------------------
ler_inteiro_campo:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    li $v0, 0
ler_int_campo_loop:
    lbu $t0, 0($s1)
    beq $t0, 59, ler_int_campo_fim
    beq $t0, 10, ler_int_campo_fim
    beq $t0, 13, ler_int_campo_fim
    beq $t0, $zero, ler_int_campo_fim
    addi $t0, $t0, -48
    li $t1, 10
    mul $v0, $v0, $t1
    addu $v0, $v0, $t0
    addi $s1, $s1, 1
    j ler_int_campo_loop
ler_int_campo_fim:
    lbu $t0, 0($s1)
    beq $t0, 59, ler_int_campo_separador
    jal pular_quebras
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra
ler_int_campo_separador:
    addi $s1, $s1, 1
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# ------------------------------------------------------------
# ler_texto_campo: $a0 destino, $a1 tamanho maximo.
# Le ate ';' e consome o separador.
# ------------------------------------------------------------
ler_texto_campo:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    move $t4, $a0
    move $t5, $zero
ler_texto_loop:
    lbu $t0, 0($s1)
    beq $t0, 59, ler_texto_fim
    beq $t0, 10, ler_texto_fim_linha
    beq $t0, 13, ler_texto_fim_linha
    beq $t0, $zero, ler_texto_fim_linha
    addi $s1, $s1, 1
    addi $t5, $t5, 1
    addi $t6, $a1, -1
    bge $t5, $a1, ler_texto_loop
    sb $t0, 0($t4)
    addi $t4, $t4, 1
    j ler_texto_loop
ler_texto_fim:
    sb $zero, 0($t4)
    addi $s1, $s1, 1
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra
ler_texto_fim_linha:
    sb $zero, 0($t4)
    jal pular_quebras
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# Pular caracteres CR e LF
pular_quebras:
pular_quebras_loop:
    lbu $t0, 0($s1)
    beq $t0, 10, pular_quebras_avanca
    beq $t0, 13, pular_quebras_avanca
    jr $ra
pular_quebras_avanca:
    addi $s1, $s1, 1
    j pular_quebras_loop

# Limpeza simples por sequencias de linhas vazias.
# Nao depende de comandos externos do sistema operacional.
limpar_tela:
    li $t0, 0
limpar_loop:
    bge $t0, 35, limpar_fim
    li $v0, 11
    li $a0, 10
    syscall
    addi $t0, $t0, 1
    j limpar_loop
limpar_fim:
    jr $ra

# Imprimir todos os candidatos e seus votos atuais
imprimir_candidatos:
    li $v0, 4
    la $a0, msg_candidatos
    syscall
    li $s4, 0
imprimir_loop:
    bge $s4, $s3, imprimir_fim
    li $t0, TAM_CANDIDATO
    mul $t0, $s4, $t0
    la $s2, candidates
    addu $s2, $s2, $t0

    li $v0, 4
    la $a0, msg_numero
    syscall
    li $v0, 1
    lw $a0, OFFSET_NUMERO($s2)
    syscall

    li $v0, 4
    la $a0, msg_nome
    syscall
    li $v0, 4
    addi $a0, $s2, OFFSET_NOME
    syscall

    li $v0, 4
    la $a0, msg_partido
    syscall
    li $v0, 4
    addi $a0, $s2, OFFSET_PARTIDO
    syscall

    li $v0, 4
    la $a0, msg_votos
    syscall
    li $v0, 1
    lw $a0, OFFSET_VOTOS($s2)
    syscall

    addi $s4, $s4, 1
    j imprimir_loop
imprimir_fim:
    jr $ra

# ------------------------------------------------------------
# salvar_resultado: abre arquivo para escrita (truncando) e grava
# as mesmas duas primeiras linhas, candidatos, brancos e nulos.
# ------------------------------------------------------------
salvar_resultado:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    li $v0, 13
    la $a0, arquivo
    li $a1, 1                 # write: cria/trunca o arquivo
    li $a2, 0
    syscall
    bltz $v0, erro_escrita
    move $s6, $v0

    # Quantidade de candidatos
    lw $a0, qtd_candidatos
    jal escrever_inteiro
    jal escrever_linha

    # Quantidade de eleitores
    lw $a0, qtd_eleitores
    jal escrever_inteiro
    jal escrever_linha

    # Registros dos candidatos
    li $s4, 0
salvar_loop:
    bge $s4, $s3, salvar_brancos
    li $t0, TAM_CANDIDATO
    mul $t0, $s4, $t0
    la $s2, candidates
    addu $s2, $s2, $t0

    lw $a0, OFFSET_NUMERO($s2)
    jal escrever_inteiro
    la $a0, saida_sep
    jal escrever_string

    addi $a0, $s2, OFFSET_NOME
    jal escrever_string
    la $a0, saida_sep
    jal escrever_string

    addi $a0, $s2, OFFSET_PARTIDO
    jal escrever_string
    la $a0, saida_sep
    jal escrever_string

    lw $a0, OFFSET_VOTOS($s2)
    jal escrever_inteiro
    jal escrever_linha

    addi $s4, $s4, 1
    j salvar_loop

salvar_brancos:
    la $a0, saida_brancos
    jal escrever_string
    lw $a0, votos_brancos
    jal escrever_inteiro
    jal escrever_linha

    la $a0, saida_nulos
    jal escrever_string
    lw $a0, votos_nulos
    jal escrever_inteiro
    jal escrever_linha

    li $v0, 16
    move $a0, $s6
    syscall
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# Escreve string terminada em zero. $a0 = endereco.
escrever_string:
    move $t7, $a0
    move $t8, $zero
escrever_string_conta:
    lbu $t0, 0($t7)
    beq $t0, $zero, escrever_string_grava
    addi $t7, $t7, 1
    addi $t8, $t8, 1
    j escrever_string_conta
escrever_string_grava:
    li $v0, 15
    move $a0, $s6
    # Recalcular endereco original: t7 - tamanho
    subu $a1, $t7, $t8
    move $a2, $t8
    syscall
    jr $ra

# Escreve inteiro decimal recebido em $a0.
escrever_inteiro:
    move $t0, $a0
    la $t1, num_buffer
    addi $t1, $t1, 15
    sb $zero, 0($t1)
    move $t2, $zero
    bgez $t0, inteiro_positivo
    # Os contadores e identificadores nao devem ser negativos.
inteiro_positivo:
    li $t3, 10
inteiro_converte:
    divu $t0, $t3
    mfhi $t4
    mflo $t0
    addi $t4, $t4, 48
    addi $t1, $t1, -1
    sb $t4, 0($t1)
    addi $t2, $t2, 1
    bnez $t0, inteiro_converte

    li $v0, 15
    move $a0, $s6
    move $a1, $t1
    move $a2, $t2
    syscall
    jr $ra

escrever_linha:
    la $a0, saida_lf
    j escrever_string

erro_abertura:
    li $v0, 4
    la $a0, msg_erro_abertura
    syscall
    j finalizar

erro_leitura:
    li $v0, 4
    la $a0, msg_erro_leitura
    syscall
    j finalizar

erro_escrita:
    li $v0, 4
    la $a0, msg_erro_escrita
    syscall
    j finalizar

erro_formato:
    li $v0, 4
    la $a0, msg_erro_leitura
    syscall
    j finalizar

finalizar:
    li $v0, 10
    syscall

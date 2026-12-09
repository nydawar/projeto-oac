.data

.eqv TAM_CANDIDATO 88
.eqv OFFSET_NUMERO  0
.eqv OFFSET_NOME    4
.eqv OFFSET_PARTIDO 54
.eqv OFFSET_VOTOS   84
.eqv MAX_CANDIDATOS 10

candidates: .space 880

qtd_candidatos: .word 0

votos_brancos: .word 0
votos_nulos:   .word 0
total_votos:   .word 0

arquivo: .asciiz "candidatos.txt"

buffer: .space 1024

msg_erro_abertura:    .asciiz "Erro ao abrir arquivo !\n"
msg_erro_leitura:     .asciiz "Erro ao ler arquivo !\n"
msg_arquivo_vazio:    .asciiz "Erro : arquivo vazio !\n"
msg_qtd_invalida:     .asciiz "Erro : quantidade de candidatos invalida !\n"
msg_qtd_candidatos:   .asciiz "Quantidade de candidatos : "
msg_conteudo_arquivo: .asciiz "\nConteudo do arquivo :\n"

.text
.globl main

main:
    jal abrir_arquivo
    bltz $v0, erro_abertura
    move $s0, $v0

    move $a0, $s0
    jal ler_arquivo
    bltz $v0, erro_leitura
    beqz $v0, erro_arquivo_vazio

    la $t0, buffer
    addu $t0, $t0, $v0
    sb $zero, 0($t0)

    la $a0, buffer
    jal ler_quantidade_candidatos
    bltz $v0, erro_qtd_invalida
    sw $v0, qtd_candidatos

    li $v0, 4
    la $a0, msg_qtd_candidatos
    syscall

    lw $a0, qtd_candidatos
    li $v0, 1
    syscall

    li $v0, 4
    la $a0, msg_conteudo_arquivo
    syscall

    li $v0, 4
    la $a0, buffer
    syscall

    j fechar_e_finalizar

abrir_arquivo:
    li $v0, 13
    la $a0, arquivo
    li $a1, 0
    li $a2, 0
    syscall
    jr $ra

ler_arquivo:
    li $v0, 14
    la $a1, buffer
    li $a2, 1023
    syscall
    jr $ra

ler_quantidade_candidatos:
    move $t0, $a0
    li $t1, 0
    li $t2, 0

ler_qtd_loop:
    lbu $t3, 0($t0)
    beqz $t3, ler_qtd_fim
    li $t4, 10
    beq $t3, $t4, ler_qtd_fim
    li $t4, 13
    beq $t3, $t4, ler_qtd_fim

    li $t4, '0'
    blt $t3, $t4, ler_qtd_invalida
    li $t5, '9'
    bgt $t3, $t5, ler_qtd_invalida

    addiu $t3, $t3, -48
    mul $t1, $t1, 10
    addu $t1, $t1, $t3
    addiu $t2, $t2, 1
    addiu $t0, $t0, 1
    j ler_qtd_loop

ler_qtd_fim:
    beqz $t2, ler_qtd_invalida
    blez $t1, ler_qtd_invalida
    li $t4, MAX_CANDIDATOS
    bgt $t1, $t4, ler_qtd_invalida
    move $v0, $t1
    jr $ra

ler_qtd_invalida:
    li $v0, -1
    jr $ra

fechar_e_finalizar:
    li $v0, 16
    move $a0, $s0
    syscall
    j finalizar

erro_abertura:
    li $v0, 4
    la $a0, msg_erro_abertura
    syscall
    j finalizar

erro_leitura:
    li $v0, 4
    la $a0, msg_erro_leitura
    syscall
    j fechar_e_finalizar

erro_arquivo_vazio:
    li $v0, 4
    la $a0, msg_arquivo_vazio
    syscall
    j fechar_e_finalizar

erro_qtd_invalida:
    li $v0, 4
    la $a0, msg_qtd_invalida
    syscall
    j fechar_e_finalizar

finalizar:
    li $v0, 10
    syscall

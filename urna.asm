.data

# "struct" candidato
.eqv TAM_CANDIDATO 88
.eqv OFFSET_NUMERO 0
.eqv OFFSET_NOME 4
.eqv OFFSET_PARTIDO 54
.eqv OFFSET_VOTOS 84
.eqv MAX_CANDIDATOS 10

#"vetor" candidatos

MAX_CANDIDATOS: .eqv 10

candidates: .space 880

# Quantidade de candidatos carregados
qtd_candidatos: .word 0

#Conta votos

votos_brancos: .word 0
votos_nulos:   .word 0
total_votos:   .word 0

#dito isso, senhores, o que eu poderia comparar o que está acima com algo mais
# "legível" em uma linguagem mais familiar? Assim:
#typedef struct {
#    int numero;
#    char nome[50];
#    char partido[30];
#    int votos;
#} Candidato;
#Candidato candidates[10];

#--------------------------------------
# Já que eu acesso tudo por bytes, como eu poderia acessar as 10 posições?
#tabelinha para ajudar:VETOR: candidates

#CANDIDATO 1:  0 a 87
#CANDIDATO 2:  88 a 175
#CANDIDATO 3:  176 a 263
#CANDIDATO 4:  264 a 351
#CANDIDATO 5:  352 a 439
#CANDIDATO 6:  440 a 527
#CANDIDATO 7:  528 a 615
#CANDIDATO 8:  616 a 703
#CANDIDATO 9:  704 a 791
#CANDIDATO 10: 792 a 879

arquivo: .asciiz "candidatos.txt"

buffer: .space 1024

msg_erro_abertura: .asciiz "Erro ao abrir arquivo!\n"
msg_erro_leitura:  .asciiz "Erro ao ler arquivo!\n"

.text

.globl main

main:

    #abrir arquivo
    
    #----explicação das instruções-----
    #instruções como li, elas carregam um número em um registrador;
    #já instruções do tipo la carregam um endereço de uma variável em um registrador;
    
    li $v0, 13 #seleciona a syscall para a abertura do arquivo syscall 13
    la $a0, arquivo #diz aonde o arquivo está
    li $a1, 0 #define modo de leitura
    li $a2, 0 
    syscall # executa a operação
    
    bltz $v0, erro_abertura #verifica se é menor que zero, se for menor que 
    #zero para a abertura do arquivo, ocorre um erro e é feito o desvio;

    move $s0, $v0 #copia o que está em um registrador para outro;

    #ler arquivo

    li $v0, 14 #syscall 14, para leitura do arquivo
    move $a0, $s0
    la $a1, buffer
    li $a2, 1023
    syscall

    bltz $v0, erro_leitura

    # Adiciona terminador nulo. Significa que coloca um \0 no final da string
    la $t0, buffer
    addu $t0, $t0, $v0
    sb $zero, 0($t0)
    
     # Ler quantidade de candidatos
    la $t0, buffer
    lb $t1, 0($t0)

    addi $t1, $t1, -48#aqui é o cálculo para descobrir a quantidade de candidatos
    #0 = 48
    #1 = 49
    #...
    #9 = 57

    sw $t1, qtd_candidatos

    # Exibir quantidade de candidatos
    lw $a0, qtd_candidatos
    li $v0, 1
    syscall
   
    #exibir o que há dentro do arquivo

    li $v0, 4 #syscall 4 imrpime uma string
    la $a0, buffer
    syscall

  #erro ao fechar

    li $v0, 16 # syscall 16 corresponde ao fechamento do arquivo
    move $a0, $s0
    syscall

    j finalizar


#erro na abertura do arquivo

erro_abertura:

    li $v0, 4
    la $a0, msg_erro_abertura
    syscall

    j finalizar


erro_leitura:

    li $v0, 16
    move $a0, $s0
    syscall

    li $v0, 4
    la $a0, msg_erro_leitura
    syscall

    j finalizar


finalizar:

    li $v0, 10
    syscall
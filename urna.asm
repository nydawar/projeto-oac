.data

# "struct" candidato
.eqv TAM_CANDIDATO 88
.eqv OFFSET_NUMERO 0
.eqv OFFSET_NOME 4
.eqv OFFSET_PARTIDO 54
.eqv OFFSET_VOTOS 84
.eqv MAX_CANDIDATOS 10

#"vetor" candidatos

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

msg_candidatos: .asciiz "\nCandidatos carregados:\n"
msg_numero:     .asciiz "\nNumero: "
msg_nome:       .asciiz "\nNome: "
msg_partido:    .asciiz "\nPartido: "
msg_votos:      .asciiz "\nVotos: "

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
    
    
    # interpretar o buffer e preencher candidatos

    la $s1, buffer       # Ponteiro para percorrer o buffer

    #1. ler quantidade de candidatos presente no incio do arquivo

    li $s3, 0            # Acumulador da quantidade

ler_quantidade:

    lbu $t0, 0($s1)

    beq $t0, 10, fim_quantidade  # Quebra de linha
    beq $t0, 13, fim_quantidade  # Volta para o inicio da linha 
    beq $t0, $zero, fim_quantidade

    addi $t0, $t0, -48  # Converte ASCII para inteiro, porque ele recebe como um ASCII ao invés de um número inteiro, por isso a conversão

    li $t2, 10
    mul $s3, $s3, $t2 #(multiplica o valor entre dois registradores e guarda 
    addu $s3, $s3, $t0 #faz a soma entre dois registradores e guarda. A diferença entre add é que esse não "estoura" o número de 32 bits, ficando no limite
    addi $s1, $s1, 1
    j ler_quantidade

fim_quantidade:

    sw $s3, qtd_candidatos

    # Pular quebra de linha (pode ser LF ou CRLF) (são códigos da tabela ASCII para represnetar a quebra de linha tanto no windows, o primeior, quanto no linux;

pular_quebra:

    lbu $t0, 0($s1)

    beq $t0, 10, avancar_quebra
    beq $t0, 13, avancar_quebra
    j iniciar_candidatos

avancar_quebra:

    addi $s1, $s1, 1
    j pular_quebra


    # 2. percorrer candidatos
    
iniciar_candidatos:

    li $s4, 0            # Índice do candidato

loop_candidatos:

    bge $s4, $s3, fim_leitura_candidatos# se $s4, que é onde está guardado a quantidade, for maior ou igual à quantidade de candidatos, encerra o laço.

    lbu $t0, 0($s1) #ler um caractere do buffer
    beq $t0, $zero, fim_leitura_candidatos # verifica se chegou ao final do arquivo

    # Calcular endereço do candidato:
    # candidates + (indice * 88)

    li $t2, TAM_CANDIDATO
    mul $t2, $s4, $t2

    la $t3, candidates
    addu $t3, $t3, $t2


    # 3. ler número do candidato

    li $t1, 0            # Acumulador do número

ler_numero:

    lbu $t0, 0($s1)

    beq $t0, 59, fim_numero  # ler até o ponto e vírgula, o que significa que ele lê apenas o número do candidato

    addi $t0, $t0, -48

    li $t2, 10
    mul $t1, $t1, $t2
    addu $t1, $t1, $t0

    addi $s1, $s1, 1
    j ler_numero

fim_numero:

    sw $t1, OFFSET_NUMERO($t3) #guarda o número do candidato

    addi $s1, $s1, 1  # Pular ';'


    # 4. ler nome do candidato

    addi $t4, $t3, OFFSET_NOME

    li $t5, 0          # Contador de caracteres

ler_nome:

    lbu $t0, 0($s1)

    beq $t0, 59, fim_nome  # Encontrou ';'

    beq $t0, $zero, fim_nome

    # Limite: 49 caracteres + '\0'

    bge $t5, 49, pular_nome

    sb $t0, 0($t4)
    addi $t4, $t4, 1

pular_nome:

    addi $t5, $t5, 1
    addi $s1, $s1, 1

    j ler_nome

fim_nome:

    sb $zero, 0($t4)   # Terminador nulo

    addi $s1, $s1, 1   # Pular ';'


    # 5. ler partido do candidato

    addi $t4, $t3, OFFSET_PARTIDO

    li $t5, 0

ler_partido:

    lbu $t0, 0($s1)

    beq $t0, 10, fim_partido  # '\n'
    beq $t0, 13, fim_partido  # '\r'
    beq $t0, $zero, fim_partido

    # Limite: 29 caracteres + '\0'

    bge $t5, 29, pular_partido

    sb $t0, 0($t4)
    addi $t4, $t4, 1

pular_partido:

    addi $t5, $t5, 1
    addi $s1, $s1, 1

    j ler_partido

fim_partido:

    sb $zero, 0($t4)


    # 6. inicializar votos

    sw $zero, OFFSET_VOTOS($t3)


    # 7. avançar para o próximo candidato

pular_linha:

    lbu $t0, 0($s1)

    beq $t0, 10, avancar_linha
    beq $t0, 13, avancar_linha
    j proximo_candidato

avancar_linha:

    addi $s1, $s1, 1
    j pular_linha

proximo_candidato:

    addi $s4, $s4, 1
    j loop_candidatos


fim_leitura_candidatos:

   
    # Exibir candidatos armazenados no vetor

    li $v0, 4
    la $a0, msg_candidatos
    syscall

    li $s4, 0 # Índice do candidato
    
imprimir_candidatos:

    bge $s4, $s3, fim_impressao

    # Calcular endereço do candidato
    li $t2, TAM_CANDIDATO
    mul $t2, $s4, $t2

    la $t3, candidates
    addu $t3, $t3, $t2

    # Imprimir número
    li $v0, 4
    la $a0, msg_numero
    syscall

    li $v0, 1
    lw $a0, OFFSET_NUMERO($t3)
    syscall

    # Imprimir nome
    li $v0, 4
    la $a0, msg_nome
    syscall

    li $v0, 4
    addi $a0, $t3, OFFSET_NOME
    syscall

    # Imprimir partido
    li $v0, 4
    la $a0, msg_partido
    syscall

    li $v0, 4
    addi $a0, $t3, OFFSET_PARTIDO
    syscall

    # Imprimir quantidade de votos
    li $v0, 4
    la $a0, msg_votos
    syscall

    li $v0, 1
    lw $a0, OFFSET_VOTOS($t3)
    syscall

    # Próximo candidato
    addi $s4, $s4, 1
    j imprimir_candidatos

fim_impressao:

    # Fechar arquivo
    li $v0, 16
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

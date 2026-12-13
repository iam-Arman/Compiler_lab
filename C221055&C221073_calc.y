%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <math.h>

int yylex(void);
void yyerror(const char *s);

/* Simple symbol table for variables */
#define MAX_VARS 100
typedef struct {
    char name[32];
    double value;
} Variable;

Variable symtab[MAX_VARS];
int var_count = 0;

double get_var(const char *name) {
    for (int i = 0; i < var_count; i++) {
        if (strcmp(symtab[i].name, name) == 0)
            return symtab[i].value;
    }
    fprintf(stderr, "Undefined variable '%s', defaulting to 0\n", name);
    return 0.0;
}

void set_var(const char *name, double val) {
    for (int i = 0; i < var_count; i++) {
        if (strcmp(symtab[i].name, name) == 0) {
            symtab[i].value = val;
            return;
        }
    }
    if (var_count < MAX_VARS) {
        strncpy(symtab[var_count].name, name, 31);
        symtab[var_count].name[31] = '\0';
        symtab[var_count].value = val;
        var_count++;
    }
}
%}

%union {
    double dval;
    char id[32];
}

%token <dval> NUMBER
%token <id> IDENTIFIER
%token SIN COS TAN SQRT LOG EXP

%type <dval> expr

/* Precedence (lowest to highest) */
%right '='
%left '+' '-'
%left '*' '/'
%right '^'
%right UMINUS

%%

input:
      /* empty */
    | input line
    ;

line:
      '\n'
    | expr '\n'   { printf("= %g\n", $1); }
    | error '\n'  { yyerrok; }
    ;

expr:
      NUMBER                  { $$ = $1; }
    | IDENTIFIER              { $$ = get_var($1); }
    | IDENTIFIER '=' expr     { set_var($1, $3); $$ = $3; }
    | expr '+' expr           { $$ = $1 + $3; }
    | expr '-' expr           { $$ = $1 - $3; }
    | expr '*' expr           { $$ = $1 * $3; }
    | expr '/' expr           {
                                if ($3 == 0) {
                                    yyerror("Division by zero");
                                    $$ = 0;
                                } else {
                                    $$ = $1 / $3;
                                }
                              }
    | expr '^' expr           { $$ = pow($1, $3); }
    | '-' expr %prec UMINUS   { $$ = -$2; }
    | '(' expr ')'            { $$ = $2; }
    | SIN '(' expr ')'        { $$ = sin($3); }
    | COS '(' expr ')'        { $$ = cos($3); }
    | TAN '(' expr ')'        { $$ = tan($3); }
    | SQRT '(' expr ')'       {
                                if ($3 < 0) {
                                    yyerror("Square root of negative number");
                                    $$ = 0;
                                } else {
                                    $$ = sqrt($3);
                                }
                              }
    | LOG '(' expr ')'        { $$ = log($3); }
    | EXP '(' expr ')'        { $$ = exp($3); }
    ;

%%

/* Built-in Lexical Analyzer (replaces separate .l file) */
int yylex(void) {
    int c;

    /* Skip spaces and tabs */
    while ((c = getchar()) == ' ' || c == '\t');

    if (c == EOF)
        return 0;

    /* Parse numbers (integers and decimals) */
    if (isdigit(c) || c == '.') {
        ungetc(c, stdin);
        scanf("%lf", &yylval.dval);
        return NUMBER;
    }

    /* Parse function names and variables */
    if (isalpha(c) || c == '_') {
        char buf[32];
        int i = 0;
        while ((isalnum(c) || c == '_') && i < 31) {
            buf[i++] = c;
            c = getchar();
        }
        buf[i] = '\0';
        if (c != EOF)
            ungetc(c, stdin);

        if (strcmp(buf, "sin") == 0)  return SIN;
        if (strcmp(buf, "cos") == 0)  return COS;
        if (strcmp(buf, "tan") == 0)  return TAN;
        if (strcmp(buf, "sqrt") == 0) return SQRT;
        if (strcmp(buf, "log") == 0)  return LOG;
        if (strcmp(buf, "exp") == 0)  return EXP;

        strcpy(yylval.id, buf);
        return IDENTIFIER;
    }

    /* Return single-character operators and newlines directly */
    return c;
}

void yyerror(const char *s) {
    fprintf(stderr, "Error: %s\n", s);
}

int main(void) {
    printf("Scientific Calculator ready (Ctrl+D to exit):\n");
    yyparse();
    return 0;
}

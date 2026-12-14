# IA-A.5 — Registro e execução manual (READ-ONLY Hosted)

**Project ref:** `dbugchiwqwnrnnnsszel`  
**Pacote SQL:** `docs/sql/FASE_IA_A5_HOSTED_READONLY.sql` (IA-A.5.1.2)  
**Procedimento operacional (Etapas A–G):** `docs/audits/FASE_IA_A5_PROCEDIMENTO_COLETA_HOSTED.md`  
**Pós-coleta / reconciliação:** `docs/audits/FASE_IA_A5_2_RECONCILIACAO_HOSTED_BYOK.md` (IA-A.5.2)  
**Este documento não implica que a coleta Hosted foi executada.**

---

## Ordem de execução

| Ordem | Bloco | Dependências |
|-------|-------|--------------|
| 1 | R16-A0 | Escolhe ramo R16 |
| 2 | R0-A, R0-B, R0-C | — |
| 3 | R15 | — |
| 4 | R01 | — |
| 5 | R02–R04 | R01 com ≥1 tabela |
| 6 | R05-A, R05-B | R01 |
| 7 | R06, R07 | Juntos |
| 8 | R16-B | R01 |
| 9 | R08 | — |
| 10 | R09-A, R09-B | CTEs independentes |
| 11 | R16-C | — |
| 12 | R10 | R08 recomendado |
| 13 | R11 | R01 |
| 14 | R12-A, R12-B | Estática; não SQL dinâmico |
| 15 | R13-A, R13-B | R13-B só local |
| 16 | **PG16+:** R16-A1, A1b, A2, A3 **ou** **legacy:** R16-A1-legacy, A1-legacy-b, A2-legacy | R16-A0 |
| 17 | R14 | — |

**R16:** se `inherit_option` existe em `pg_auth_members` → PG16+; senão → legacy. **Nunca** misturar ramos na mesma sessão sem anotar erro.

---

## Classificação R0-B (inventário nominal ≠ compatibilidade estrutural)

| Valor | Quando usar |
|-------|-------------|
| **PRESENTE_NOMINALMENTE** | Só após R0-B / R01 (nome existe) |
| **AUSENTE** | Não encontrado no catálogo |
| **PRESENTE_MAS_NAO_VALIDADA** | Após R02–R13 (drift estrutural/ACL/corpo) |

---

## Modelo de registro

```markdown
# IA-A.5 — Registro de coleta Hosted (READ-ONLY)
Project ref: dbugchiwqwnrnnnsszel
Data/hora (UTC-3):
Operador:
Dashboard ref conferido: [ ] Sim

## R16
R16-A0: inherit_option/set_option? [ ] PG16+ [ ] legacy

## R0-B (nominal)
| migration_local_ref | obj_kind | obj_name | existe_no_catalogo | classificacao |

## Por bloco
| Bloco | Status | Linhas | Arquivo local | Notas |

## R13-B
[ ] Arquivo privado local — não anexado bruto

## GO documental BYOK
[ ] NO-GO [ ] PENDENTE [ ] Parcial — notas:

## Leitura conjunta
[ ] R05+R06+R07 [ ] R08+R09+R10 [ ] R12+R13-B [ ] R16+R16-B/C
```

---

## Sanitização antes de compartilhar

- Não enviar export de R13-B.
- Sem PII, JWT service_role, connection strings.
- Policies/funções: resumo, não `definition` integral.
- R16-A1b: preferir resumo para roles JWT.

---

## Privilégios efetivos

R06 e R07 **não** são prova isolada. Cruzar com R10, R16 (ramo correto), R16-B/C, R05, R13-B (local).
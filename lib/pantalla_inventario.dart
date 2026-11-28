// ============================================================================
//  AbastoYa · Tarea 2 · Pantalla de INVENTARIO (UI) en un único archivo
//  Basada en el diseño de la Tarea 1.1 (Hackathon S02, pantalla "Inventario")
//
//  Cómo probarla sin tocar el resto del proyecto:
//      flutter run -t lib/pantalla_inventario.dart
//
//  Este archivo es independiente: no importa nada de tu proyecto. Trae sus
//  propios datos de ejemplo e imágenes (incrustadas en base64), así que no
//  necesita internet ni carpeta assets/.
// ============================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// 1. COLORES (los mismos de theme.dart de AbastoYa)
// ---------------------------------------------------------------------------
const Color kRojo = Color(0xFFB71C1C);
const Color kFondo = Color(0xFFF9F9F9);

// ---------------------------------------------------------------------------
// 2. DATOS DE EJEMPLO
//    Es solo la parte visual: la lista vive en memoria y se pierde al cerrar.
// ---------------------------------------------------------------------------
class ItemInventario {
  final String nombre;
  final String categoria;
  final String unidad;
  final String? imagen; // clave del mapa de imágenes; null = usa un ícono
  double cantidad;
  final double minimo;

  ItemInventario({
    required this.nombre,
    required this.categoria,
    required this.unidad,
    required this.cantidad,
    required this.minimo,
    this.imagen,
  });

  bool get agotado => cantidad <= 0;
  bool get stockBajo => cantidad <= minimo;

  String get estado {
    if (agotado) return 'Agotado';
    if (stockBajo) return 'Stock bajo';
    return 'En stock';
  }

  /// Para ordenar por estado: primero lo más urgente.
  int get rango => agotado ? 0 : (stockBajo ? 1 : 2);
}

const List<String> kCategorias = [
  'Todos',
  'Ingredientes',
  'Empaques',
  'Bebidas',
  'Limpieza',
];

const List<String> kUnidades = ['kg', 'L', 'pzas'];

IconData iconoCategoria(String categoria) {
  switch (categoria) {
    case 'Ingredientes':
      return Icons.restaurant;
    case 'Empaques':
      return Icons.inventory_2;
    case 'Bebidas':
      return Icons.local_drink;
    case 'Limpieza':
      return Icons.cleaning_services;
    default:
      return Icons.category;
  }
}

/// 2 -> "2", 1.5 -> "1.5"
String fmtNum(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Color e ícono de la etiqueta de estado.
(Color, IconData) estiloEstado(String estado) {
  switch (estado) {
    case 'Agotado':
      return (Colors.grey.shade700, Icons.block);
    case 'Stock bajo':
      return (kRojo, Icons.warning_amber_rounded);
    default:
      return (Colors.green.shade700, Icons.check_circle);
  }
}

// ---------------------------------------------------------------------------
// 3. IMÁGENES DE PRODUCTO (PNG de 112x112 incrustados en base64)
// ---------------------------------------------------------------------------
const Map<String, String> _imagenesBase64 = {
  'queso': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX/99//9d7/9dz/9Nr/9Nj/89f/89b/89X/89T+89T/8tT/8tL+78j96LH96a754qz85Jf74Y774Iv74Ir74In73of623r3z1n4zEn3y0n3ykb2yUf2yUb2yUX2yUT2yEP1x0P2x0D2xz71x0DvwD7ptDPosjHosjDosi7lsi7nsCzkrSfcpiHZoh7YoR3WnxsiJ4KFAAADQElEQVR42u3Za3OqMBAGYK+lB7VVFMUoDVYiChj+/787G64BCRdBZzqT/dhpeZo3u1vGDj7eXAMJSlCCEpSgBCUoQQlKUIISrCoF6kN5CxhS0/F4NJ6OldeCHDWbzxdf2nagvgjMKIVR38vVRtc3+nU1mPUMMkmZTsZQQC2+liEF2FrTVjpxF8NZX2BEsUONP2NKTyhNW0NpAJL5SO0MZvlNwqtaLrWI0hIqKgAv7uHfRHkeLHbFclVOpeCVeLvKxhm06go+v5JioEM8vapxBq26QkhxoHPxvivER3DKKLW8K2oqBq+kolUfwPhUWjuKByFUeyZsnDyoTGa73W673eorVtp6A7VuC4K4G6oNwfn+hDHeGxGrhWxjNwFB3Iqu8QE08OFo/uAT1M8+PK6euJs6NwWhcZYCsQQ8mlBHqMjFh8StjZkDr6IdJwKjYuzxJ3brY85A5yLacdUg5zaJmQMdIthxjcDUPSATV8TMg45gx7UBkWFZCJnimHOgYMe1AJF1833PRuKYVzmwfMc1B5HlB5QGNBGLbhhzHizbcc1B4xbcoahferthzKfzxeGL7bjia1VjEA5I76GYP2LONfMga5zJK0HTKoAgfhdatcUdejSK1GoBXtz2IDZhFDCANgWRBsQQaPCNvYAIwfQxBNk+pT5BVVNKOoMIEc/3fcJyRKZtW0bllLpdQWR5MHwwfn7YKlG44iml1L10BL1w+Gp6hZ/Sbic0SOzd78ENFe+WO202NPkjtgXjUSg5YtpKvYLpYx4GHtnQSh7XsemvdnVeASJCw1bKYk6n1HY7RZqB9H7mnx5fLDFw+rVoSlFObAlirmmoV5Iff7HJlObE1idMM6VcolzS+YuN+pYX28+hDfMcenyDCMDsh9wOq81y4W7uXu7B3LScy9ZBJj6xvGHgbPuMcs9Nrza4la/WVHzmrwWQqHgMdAuDDjzRvkvEp8Cy5yHCgnbF+zUW+wIhVRa0UbHPI7E/ELOgcWUKTOwPbFBMfCvIxPeCIDpNwMOxt9rb9e+l+9/Tb291wtdq8GOqLvqtr3nhXf/hc5rRsN+a1H0w9Kn2WZ+q/DeCBCUoQQlKUIISlKAEJShBCf4J8D94R2TJ3+FO5wAAAABJRU5ErkJggg==',
  'tomate': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX/9fH/8u//8O3+7ev+6uj/6ef86eb+5+X95+X95+T95+P85+T95uP85uP95eL85eL85OL85OH45eH13tnkzsTyrarwbmjvbGbvbGXojYtThEjta2XlYV7dTkzYPj3VNjXUMjLUMTHTMTHTMDBeVSsWWxzTLzDTLy/SLy/WLS7SLS3SLCzSKirRKivRJibQISIhZdVQAAAE4klEQVR42u3a23ayOBQA4HCw1jHCRAIW5RBJnVjQ8P5vNxu0q4dfQgLqmrWGfdHqhX7dSXZCkqLFkwNN4ARO4ARO4ARO4AR2xQriqeAMYv5EcBVArF+fBa5mwfZwOFDbfx54mMC7gPP5X7fB+WPA17U/W90A5wuT8WoE0nUr/gJnNJgvHwEu51fxJwieu3xMHy5nF3Hl0Ba01ldv9ahRurqIaytuwG2ToalnWBZX0dm2YDBbGnumddiKlxZtOnFp7BkX/moeUDe+gFuHBjP/kTMNJv7MQTbdXkG6RrbrEfwg0PdcyyY0jJP3C/iexnEY2MjBBqY2SF4tOwiT7FTX8uP9sN0etsfmdZbE1EGuNqkJkgXywiSv5YkzVggQD+/Hj4IxXsn6nzQMtEkt0MNoEaZSlgAIiCOI2+PHsXnNCyZkncUBeiH3AonthGl9YvtWa8WP49Vro2AVkAT5+B4g9hBNgCvEt4Acj9/f84YMLY0ke0Hi2nElf3IX8mdwdqqjlU3GgsQmu1owoREFq1OKyDiQ2EFaw0jhXJRNGlxJMpmHFhkDEovmkglenqs9Ywx+CSXJShn25IjU+dH8xER5ztNkB5GkWVkpxULInhxVoOcEmYTSZukmiqJN8yNKsrNS5KInRwWIX/wUvHO2izZvbxsI+BlFqVosypyqxqoC9K2oZqICr9UuAWSPyGS6esEDQGKF4Il98t1rIspKtVhHlm8O+k7ASs7P6W/vLUqqnuqoFd3YCXr2rklQ/JHgZrPLSyW4P2Wks1G7QN8OZTOdsd1vDlLMelOMO1NEnQkmcj8U5FUWuNgI/ExQ8CT6U+xpUmWKqGuIXnrw9qBRj9LmY6eUzE1A7Ab55VvLfPdL7G/RthjDjtK4DRIU15clCSYamGd+eGm/J/YysT0D8HPIXBs1eruSbzuY2iqNtbF72KCOFv1qNsgxaebuBo2iXVoKrdVYhrd35Eg5Rq9/rciSXbNWwPrEzlpe9zhF6i68LjnnimUQeXkuuR7Y2Yk3QQ/Wif2PLuGigiiFJnctDKwNfo2ZbybX1lSjpmOUpn+AhsFLRh1d8KvsR0TRUfqorypGgPZ/GcyfC85IdhoL8pJqgzfLwtQzKgt4nhkNwnPNDA+c2oaE2dTmW98n70EBk7elP3ljZ3Tld9V95yPGyLmNl3ng4CGPGIO7ML3tdYC+Q8uRXdj1tI8WiwdUouJJuOu5FIVj2hQ2UIYPwjBu0lGzG3VWZuCoFBUJKjakr4MrgwuoiZXxhtQePNuodmvKLffAWoRN/suQQwW8gOmGDSkJaNABe/x2l59X+wGTjPKgBqkPok6C37MDe4++YJnihWlF2HjE4R5UY2XQj7wAbzECbHLM9UcOq2TsqL3+A1pEs5pxzXrgIfLw2CPo5khYp1kZ1zkQ1jhkbw69895T6H0hq5jYdzhkb4/1g0gA2dmwnBVSJhS9/n2nixLiIgrkqbhl8j0ra5mEtq11N6N3FYSJg2icybq9CfrcmXJewLtK1vkOOM+762WXB2QQRu1d16kSBQSvKimb264wsGxP9x5R/zrPIy+WRWgcJVkGEkSWpbv2Ps8lnvbXmFxYYp+82MhygoCGTQSBaxnfWBpeyWKPEOy6dhuuu/CJh82+Ycg/f2Ds+Z7vexgP+PD0X18TOIH/Q/BfCTRFdP7HRrcAAAAASUVORK5CYII=',
  'harina': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX///////7//v7+/Pr69fL58er38ej38Of38OX28OX27+X27+T27+P17eL07N7y6tvy6Nft6N3v5M7u4MTs3L7p2LXp17Pp1rLo1rHo1bHo1bDo1a/o1K/n1K7n1K3n063n06zn06vvzMnizqjWv5fSu4/Su47Su43Ru43Ruo3RuozMtYi7pn+3oXjBQjO/NSbViocuAAAC9UlEQVR42u3a4XaaQBAF4BFUKAE1IAoIaqLQqmny/m9Xj1XBdGeHGbCHH9wX+LK4l2X2BF7+c6AHe7AHe7AHe7AHOwjazDQFf0yYaQiOZ3te8mDkNgC9UXwqDoz8PO3tJqDt7Q95wUl+9MeuGPRGwZHnFflpM/LEoDveccHisJ/YYnA8OxTc5Ke5dtsAsWVyNnjUbxvQb5ljwV+ifttAq1vmL6jdNtoV7k6/juwcjvnUFoGOtxNmpnmmOOja06UsK18GWrMskSR+k4L+WgauA0vyG7pjfxvLwLls01jBWgamoetIQHsuA5PVwhOBzjwTgsuJBHS8xSqRJZtZbvdBcQ3Pu2arKWKHwLG/iYWgrojQeu+loLyG516EeBGfAy4EoOOGqRiM8CMYnlBDbRFxcLK8gikjcrBSw5CRiCwiCabh0KyfYBtJwVsN09CE+rmCmiK2Cg4agPcaSkBdETsDOl64SqqgQeQBTFZTrBdA9V60Qk0RMdCeRg+gMSRiPoBrnwmWvb+ABgw/ibyDWYKaItYHv/T5BgZc8H78lqCO/PwG4kVEweAf8IsBZnNuLe7Hb2WFujyCmiIyQMZvyAfL4/daC/OdyPD8V5UgXsS6ILP4XNC1prfvC/LVdj0JjQcw3mBFBOq8v4IDU30ODw3lCvHmAzVuX8ABmKcPdV7BUIHo2A3UZ/cN/PitDgZizQdq3C5B5QIxEB27gfrsloF4EYEat2WPFB+7gfrsvp2Hr0iGZ0YBokWsC3KLzwOr0y9VfAREi1gbZK6QCVbGbSmIFRGocfsMDupHCFan3zQ02LOFbuwmwSQKGAlTauwGetzeMpKSYzfQ43Yc1Q89doN+3G4QBtjg1ou+/+oGKL/1ou+/OgE2ufUi7786Ad7H7YaicuyGtq/ZqCKCbtxuFvXYDU+qIVrEZ4JBXbCNGqJFBN243QxUj93wrBpiRVSDWRtgUhd0vOU6ayNbVRGVL+9ZS6n7SF+sllL75e22lP7fzHqwB3vwkj8/0Rbu8zC0FwAAAABJRU5ErkJggg==',
  'pepperoni': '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',
  'caja': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX48+328er28Or17+j17ub07eT07OT07OP07OL06+L06+Hz6+Hx59vx4svw37/w3brw3bnv27rq1sDmyqbfuYvarXfaqm/ZqW7aqW3ZqW3ZqWzZqG3ZqGzZp2vYp2rYpWfWpGjPnWXMmGHMl2HMl2DKl13Lll/LlV3Kk1rHklm8iVK5hEu4g0u4g0q3gUi1fkPI9JRVAAADvklEQVR42u3a23aiMBQG4IA4CsFDIZyUg1DHChT7/m83O4UqQoCg2JtJ7rpq+639u/8bAlr88kECFKAABShAAQpQgAL8NVBTl9ry10BV+yPPFGmuqb8BwmQzSTMIedOl2WK8icYON5eUlWlFcCzTgB807XWgqi1mkm4QP4ocz3NCaq5keVy0aMSewNdm0OF8x/Ph7B0PZGJgeTZigxB3lLKsUy2wnb3/czzH/x5TkRRVmw6keyJjg1gmIVYQRaHveVfTodESU5flP1zRIq4oyz2xN+v1m2kSK7xD984efkcMTeKJFg1XDqIkIDh7+22zBZOBek5QRTu4QYijcnYUwRR+AOBms92yUceBbSLGYDkRR+WCcitLcMNC6xs0UE40XDmn+q5uYBP1bls7WE4mqGmNyjHAGrqxouunBsuJ2JX7jjKsaUywQtckqn+wv5yIXTnYAK9W8B4QyAbYX84GqMjlnvhO41+MA+vlVHrBqnKOzzijwFo5u8Gloqfpwbb3oc8Gt1B8fhCObUdxYshaN5hdsjT2bdcPmCBsJN1MTtDdhXGSnA2pFywul+wMYzJIjxDzbd1C2aDrhof4eDoOgp85kHmWhGA2o4Wv126jDHDn+oc4OZ2ORw6wKIpvM43dZrSetw/aaAuE4SqNF6TnAtH+PbTHZKB3oOsGNMqKGwGWY2bMDWqgNdDdHW7DjQQrM0sPEG27KDV0W4E0Srond2cUWEZbZEfWBl3RyLYDqvnN4R4Dfzaoo5wUDcOycm3tIZCal+5y1irHPA+BPxvEKueuI8onwa5y3lVuYrBdzmblXgDWy9mu3CvAWzkZlXsRWEabH0883FRgked83GRgIUABClCAAhSgAAUoQAG+EiwmBz96wfzrkufTge/J8Zx2g4sFNpzs6yvnMHnAJPlIj5apz5fdTxORpJunL44xB8EkOZ3PMVnN0Lzv8SXGCloYFoxZ9Jv94HuSnNOYGDqaqXjgETR8QEK6GRc02sdAGuUHRClJc6zyPGTHeI7kFUn7ou0EE9gTiNJYIEXD/NcIGEP2fdF2gDTKk2VgSV7g5biLklu0MOYnFwh7kp73Jt0TrD5yFUQ3SDZIxoq2BX5XDqKct/dkxGWXilUZxmSUswH+VI5GqT53nUc3iFHOOnirnILxBBeWS1Y5r+Bd5TguZvmuZNvlrMDeyj136dwoJwWHKvf0tfpdOU/DlZvgxYFaOT+GKzfNqxFVOdNkuHJTvfxRlpOjchO+3gIbxFG5SV/gWaoP/qF4RUmAAvwPwX8YmZiyNR/VMwAAAABJRU5ErkJggg==',
  'refresco': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX//////v78/v73/v76+vr19vf19PT78/Pz8/Pz8/Ly8/Pz8vLy8vLx8fDy7+/r5uXp3NvRv73TvLujdGt7TDjDMzGBSDZ6SzhmPzBYMSRQLCBNLCBRKx+hKiZPKh5OKh5KKh7JKCjGKSnGKCnGKCjFKCjHJSXEHh6kIyOLGxuLGhqIFhZaKB5KJxpKIBRDHQ+31WsDAAACjElEQVR42u3a2ZKiMBQG4IPN4rgAhs6otBLNIJT7+7/dJG5kqEJDk6RrrPwXlHdfnZDkBBD6hgMWtOD7gcNatINeLbrBYVRLqBUcetFyuxSzRR+hXnC7F7PbaweX+60YI+CuigUtaEEO7gyDW7FCtu3oBft+OEHzbHHPKUGRN9QJ9ge98fxIbklPExi07IhtwZEfzY9ZBbp62xMDvX/B3tiCFrSgcdAPzYIhoIfHwKT3a6QVHAM6kQdI0nNrEdp6Z8H7jgidvG+I0M1rL0JHr7UIXb22IrTxspSQriK0qa8pbUSQX39pukizziLIerMpz5xkHUWQrW/6ydMEyosgef/S6ScrsBm8iP5ICTh22Xx5CXLRH6gArx3wNchEmWYlCRIZ8GRBC/4kKCyLxigFV3dwRVZN+VIHzrLD4QYuDs1RBA69CG82m9/cmy43T1Kij5EisFjfQLzO102hKsE/D/BaTE4prReoC8xzrhUFv+ZitIGUlmWBMbvm1ARIizJBcRDEKKEl1Q/SEiO4JcaiqAkscQTONS4EiSBqAosY3HuFDgRCjXrAMqk8YD+RdjB2nAp0nAAXVCe4xAEIIBOru2gGBM0gLmpD6moeUlwicdI4EOueNAUOqzF1xBHVtvATB1w+rHzpi6tC49YWXotjyzAxsLVt+GYaB4yMEDaxebP2VJQ5ThLen4y0J95/86JkPdFUA86vPb/G6QMboxRc0zv4JIpAfhA+3A/Cs8OzqDzqf91O3sdVc1Q+cmcLww8z9oHUgv8H+PRtovKXCtn8kpQQQyB5HdXgZTch71zhe4MklYk6MD2fZKKoH/b98UQykafiiMHEnmRk/uki96FEMqo+lCiNBS1owZ8H/wLNT4AxRCd6RwAAAABJRU5ErkJggg==',
  'limpiador': 'iVBORw0KGgoAAAANSUhEUgAAAHAAAABwCAMAAADxPgR5AAAAkFBMVEX////+///+/v/8/v/4/P/y/f/z+v7w9/3t9/7r9v3o9P7o9P3n9P3n8/3m8/3m8vzl8vze7vva6vjM5fq02Pex2fmszu+HwvRVqO9No+07n/Itkegrj+ciiuUhieUgieUfieYfiOUeiOUciOYbhuUahuUVg+QlcsgVZ8IVZcARgeQVXrcQSaIOR6ENR6EFP504UnqrAAADoUlEQVR42u3a2ZaqOBQGYJQpORkMQxFAKYUusaRQ3//tOsFZaMQCvDid/6LWUlx87rATJZaG3hxNgQpUoAIVqEAFKlCBClRgr2BCmMyM4lFBQmjFzBAApmnohmnCEcBrOQBapqnrpjlz3SDgYbjZcJOJN4Ig6Q82lOO6fhCEfLP5KcvDMRtbUIAxAHFfsKGc8uLs9+Uxh8CcIZ/zDwZ7gqShnP3F2e32VcpDZEhPiPUSXwEJdAX0WM7u7Fyy25fuH17FrV3Hl0Dgbrbbn/tymlIeuHkEPdAb/P4W5L495WFjfUgvIL2u4bHCbQdzdwiAEIP6iP4K/G9SXM9Tn0Y6cT0iPIjwAOCdeVFK+fjUU6UHIEAUQobuO/XX4F2ZhzNTlhux0IQ8CFxACYbs43Fce4Bn80bxXNeUC4NYgGR7Yli1DkODgZL8CdhVgZDOZtUiW1Xl1OdGdxBjCuugmJeBgdkphDx0ZSBBB75eIRXXHkLbqYOiQoNAiBhtXJqqAvHLILMN6Dqu4zWCWByihkXrs1x0jeeAl7sUY8Pj0ULmuz6k28+5OBCHvgVpg/j4EdUBxMjmWZF/rb/W6wZvm/8jDuVFETp207Dil1cabIdFlizTNF2lX3k92UocWiZJETmNn/GvgszgRZJmx6wacjqUJUVo4/4gsb0sPXvtSYrAor3BqsBOXrbMI0B6gxhG+bIbmGbJ/Zz7DYihu/jqNqKyRP/pmD4HHQWOBKar9gwOrp9kaHC1mLdlMU8GBVfrBbPbExafg4JzS2vP4KA91aeX6LqmiT83T0yHB7XpuZjJRNMsWbF+qU/XRgQF54s7wzCwru9hTHAysXlcJXQvNY4J6lMeR9KL4hDI0R0Z1DX/6EmRn0scE5ycBrQibW0yMjjRrPAKxt6pxL8IFPP9BozQ6EMqTh3cNM10/KaZTMWYnqZF7LyhS8W5nfOg+m+Z+OLkgIvqIn5daMYFJWN73p+3Ld6yU6urefXGBiWm3z4cH3yMAn8BAr09g4PGW7+1ibvb8Enm4lWDftUvnkS+aFDw80lSdX+oQAWOB760MfTRG0SIxeuuYJZ5dt+tL8SMsOvmXrqOB/jRmVp+VzApuMH6b9BSq2OJST5nEPcHRZ9GRbJ8dh2XSZ54z/dnu+x5U+CERZ4tW5PlxdyzGBoCRBTaQZTkrclizrp43X4oIdgCnt8aDxmQoqFAMTkIsFpjI4bRgKCokran63nUv7coUIH/Q/Bfsebd648fSSkAAAAASUVORK5CYII=',
};

// Se decodifican una sola vez (los "final" de nivel superior son perezosos).
final Map<String, Uint8List> _imagenesBytes = {
  for (final e in _imagenesBase64.entries) e.key: base64Decode(e.value),
};

// ---------------------------------------------------------------------------
// 4. APP
// ---------------------------------------------------------------------------
void main() => runApp(const AbastoYaApp());

class AbastoYaApp extends StatelessWidget {
  const AbastoYaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AbastoYa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kRojo, primary: kRojo),
        scaffoldBackgroundColor: kFondo,
      ),
      home: const PantallaInventario(),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. PANTALLA PRINCIPAL: INVENTARIO
//    Barra superior + buscador + botón Agregar + filtros + lista + barra
//    de navegación inferior.
// ---------------------------------------------------------------------------
class PantallaInventario extends StatefulWidget {
  const PantallaInventario({super.key});

  @override
  State<PantallaInventario> createState() => _PantallaInventarioState();
}

class _PantallaInventarioState extends State<PantallaInventario> {
  final TextEditingController _buscador = TextEditingController();
  String _busqueda = '';
  String _categoria = 'Todos';
  String _orden = 'Nombre';

  final List<ItemInventario> _items = [
    ItemInventario(nombre: 'Queso mozzarella', categoria: 'Ingredientes', unidad: 'kg', cantidad: 2, minimo: 5, imagen: 'queso'),
    ItemInventario(nombre: 'Salsa de tomate', categoria: 'Ingredientes', unidad: 'L', cantidad: 1.5, minimo: 3, imagen: 'tomate'),
    ItemInventario(nombre: 'Harina de trigo', categoria: 'Ingredientes', unidad: 'kg', cantidad: 8, minimo: 5, imagen: 'harina'),
    ItemInventario(nombre: 'Pepperoni', categoria: 'Ingredientes', unidad: 'kg', cantidad: 4, minimo: 3, imagen: 'pepperoni'),
    ItemInventario(nombre: 'Aceite de oliva', categoria: 'Ingredientes', unidad: 'L', cantidad: 0, minimo: 2),
    ItemInventario(nombre: 'Caja de pizza (grande)', categoria: 'Empaques', unidad: 'pzas', cantidad: 50, minimo: 20, imagen: 'caja'),
    ItemInventario(nombre: 'Refresco de cola', categoria: 'Bebidas', unidad: 'pzas', cantidad: 12, minimo: 10, imagen: 'refresco'),
    ItemInventario(nombre: 'Limpiador multiusos', categoria: 'Limpieza', unidad: 'pzas', cantidad: 3, minimo: 5, imagen: 'limpiador'),
  ];

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  /// Aplica búsqueda, categoría y orden.
  List<ItemInventario> get _visibles {
    final q = _busqueda.trim().toLowerCase();
    final lista = _items.where((i) {
      final okCategoria = _categoria == 'Todos' || i.categoria == _categoria;
      final okTexto = q.isEmpty || i.nombre.toLowerCase().contains(q);
      return okCategoria && okTexto;
    }).toList();

    int porNombre(ItemInventario a, ItemInventario b) =>
        a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());

    switch (_orden) {
      case 'Cantidad':
        lista.sort((a, b) => a.cantidad.compareTo(b.cantidad));
      case 'Estado':
        lista.sort((a, b) {
          final r = a.rango.compareTo(b.rango);
          return r != 0 ? r : porNombre(a, b);
        });
      default:
        lista.sort(porNombre);
    }
    return lista;
  }

  int get _productosBajos => _items.where((i) => i.stockBajo).length;

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ----- Detalle de un producto (hoja inferior) -----
  void _verDetalle(ItemInventario item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final (color, _) = estiloEstado(item.estado);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ImagenProducto(item: item, tamano: 72),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.nombre,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(item.categoria,
                            style: TextStyle(color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                  EtiquetaEstado(estado: item.estado),
                ],
              ),
              const Divider(height: 28),
              _FilaDetalle(
                  titulo: 'Cantidad actual',
                  valor: '${fmtNum(item.cantidad)} ${item.unidad}',
                  color: color),
              _FilaDetalle(
                  titulo: 'Stock mínimo',
                  valor: '${fmtNum(item.minimo)} ${item.unidad}'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() {
                          if (item.cantidad > 0) item.cantidad -= 1;
                        });
                      },
                      icon: const Icon(Icons.remove),
                      label: const Text('Salida (-1)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: kRojo),
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(() => item.cantidad += 1);
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Entrada (+1)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ----- Formulario "Agregar producto" (hoja inferior) -----
  void _abrirFormulario() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => FormularioProducto(
        onGuardar: (nuevo) {
          setState(() => _items.add(nuevo));
          Navigator.pop(ctx);
          _mensaje('Producto "${nuevo.nombre}" agregado');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _visibles;

    return Scaffold(
      appBar: _barraSuperior(),
      body: Column(
        children: [
          _buscadorYBoton(),
          _filtroCategorias(),
          _resumenYOrden(visibles.length),
          Expanded(
            child: visibles.isEmpty
                ? const _SinResultados()
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: visibles.length,
                    itemBuilder: (context, i) => TarjetaProducto(
                      item: visibles[i],
                      onTap: () => _verDetalle(visibles[i]),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _barraInferior(),
    );
  }

  // ----- Barra superior roja con logo, título y avatar -----
  PreferredSizeWidget _barraSuperior() {
    return AppBar(
      toolbarHeight: 72,
      backgroundColor: kRojo,
      foregroundColor: Colors.white,
      titleSpacing: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
                color: Colors.white24, shape: BoxShape.circle),
            child: const Icon(Icons.storefront, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AbastoYa',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('Inventario',
                  style: TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
        ],
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 16),
          child: CircleAvatar(
            backgroundColor: Colors.white24,
            child: Icon(Icons.person, color: Colors.white),
          ),
        ),
      ],
    );
  }

  // ----- Campo de búsqueda + botón Agregar -----
  Widget _buscadorYBoton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _buscador,
              onChanged: (t) => setState(() => _busqueda = t),
              decoration: InputDecoration(
                hintText: 'Buscar producto...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busqueda.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _buscador.clear();
                          setState(() => _busqueda = '');
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kRojo,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              minimumSize: const Size(0, 48),
            ),
            onPressed: _abrirFormulario,
            icon: const Icon(Icons.add),
            label: const Text('Agregar'),
          ),
        ],
      ),
    );
  }

  // ----- Chips de categoría (con scroll horizontal) -----
  Widget _filtroCategorias() {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        itemCount: kCategorias.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cat = kCategorias[i];
          final activo = _categoria == cat;
          return ChoiceChip(
            avatar: Icon(
              cat == 'Todos' ? Icons.apps : iconoCategoria(cat),
              size: 18,
              color: activo ? Colors.white : kRojo,
            ),
            label: Text(cat),
            selected: activo,
            showCheckmark: false,
            selectedColor: kRojo,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(color: activo ? Colors.white : Colors.black87),
            onSelected: (_) => setState(() => _categoria = cat),
          );
        },
      ),
    );
  }

  // ----- "Total de productos" + menú Ordenar -----
  Widget _resumenYOrden(int total) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text('Total de productos: $total',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          PopupMenuButton<String>(
            onSelected: (o) => setState(() => _orden = o),
            itemBuilder: (_) => [
              for (final o in const ['Nombre', 'Cantidad', 'Estado'])
                PopupMenuItem<String>(value: o, child: Text('Ordenar por $o')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Ordenar: $_orden',
                      style: TextStyle(color: Colors.grey.shade700)),
                  Icon(Icons.arrow_drop_down, color: Colors.grey.shade700),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ----- Barra de navegación inferior (mismas pestañas que AbastoYa) -----
  Widget _barraInferior() {
    final bajos = _productosBajos;
    const nombres = ['Inicio', 'Inventario', 'Registrar', 'Proveedores', 'Más'];
    return BottomNavigationBar(
      currentIndex: 1, // esta pantalla es la pestaña "Inventario"
      type: BottomNavigationBarType.fixed,
      selectedItemColor: kRojo,
      unselectedItemColor: Colors.grey,
      onTap: (i) {
        if (i != 1) _mensaje('"${nombres[i]}" no forma parte de esta tarea');
      },
      items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Inicio'),
        const BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2), label: 'Inventario'),
        const BottomNavigationBarItem(
            icon: Icon(Icons.add_circle, size: 36, color: kRojo),
            label: 'Registrar'),
        const BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping), label: 'Proveedores'),
        BottomNavigationBarItem(
          icon: Badge(
            label: Text('$bajos'),
            isLabelVisible: bajos > 0,
            child: const Icon(Icons.menu),
          ),
          label: 'Más',
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 6. COMPONENTES REUTILIZABLES
// ---------------------------------------------------------------------------

/// Foto del producto. Si no tiene imagen, muestra el ícono de su categoría.
class ImagenProducto extends StatelessWidget {
  final ItemInventario item;
  final double tamano;
  const ImagenProducto({super.key, required this.item, required this.tamano});

  @override
  Widget build(BuildContext context) {
    final bytes = item.imagen == null ? null : _imagenesBytes[item.imagen];
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: tamano,
        height: tamano,
        child: bytes != null
            ? Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true)
            : Container(
                color: Colors.red.shade50,
                child: Icon(iconoCategoria(item.categoria),
                    color: kRojo, size: tamano * 0.5),
              ),
      ),
    );
  }
}

/// Etiqueta "Stock bajo" / "En stock" / "Agotado".
class EtiquetaEstado extends StatelessWidget {
  final String estado;
  const EtiquetaEstado({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final (color, icono) = estiloEstado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 12, color: color),
          const SizedBox(width: 4),
          Text(estado,
              style: TextStyle(
                  color: color, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// Una fila de la lista de inventario.
class TarjetaProducto extends StatelessWidget {
  final ItemInventario item;
  final VoidCallback onTap;
  const TarjetaProducto({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 1,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ImagenProducto(item: item, tamano: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(iconoCategoria(item.categoria),
                            size: 14, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(item.categoria,
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${fmtNum(item.cantidad)} ${item.unidad}  (mín. ${fmtNum(item.minimo)} ${item.unidad})',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EtiquetaEstado(estado: item.estado),
              Icon(Icons.chevron_right, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilaDetalle extends StatelessWidget {
  final String titulo;
  final String valor;
  final Color? color;
  const _FilaDetalle({required this.titulo, required this.valor, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titulo, style: TextStyle(color: Colors.grey.shade700)),
          Text(valor,
              style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _SinResultados extends StatelessWidget {
  const _SinResultados();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            const Text('Sin resultados',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Prueba con otro nombre o categoría.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. FORMULARIO "AGREGAR PRODUCTO" (campos de texto, listas desplegables y botón)
// ---------------------------------------------------------------------------
class FormularioProducto extends StatefulWidget {
  final void Function(ItemInventario) onGuardar;
  const FormularioProducto({super.key, required this.onGuardar});

  @override
  State<FormularioProducto> createState() => _FormularioProductoState();
}

class _FormularioProductoState extends State<FormularioProducto> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _cantidad = TextEditingController();
  final _minimo = TextEditingController();
  String _categoria = 'Ingredientes';
  String _unidad = 'kg';

  @override
  void dispose() {
    _nombre.dispose();
    _cantidad.dispose();
    _minimo.dispose();
    super.dispose();
  }

  /// Acepta "1,5" y "1.5". Devuelve null si no es un número válido.
  double? _numero(String t) => double.tryParse(t.trim().replaceAll(',', '.'));

  String? _validarNumero(String? t) {
    final v = _numero(t ?? '');
    if (v == null) return 'Escribe un número';
    if (v < 0) return 'No puede ser negativo';
    return null;
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    widget.onGuardar(ItemInventario(
      nombre: _nombre.text.trim(),
      categoria: _categoria,
      unidad: _unidad,
      cantidad: _numero(_cantidad.text)!,
      minimo: _numero(_minimo.text)!,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Sube el formulario cuando aparece el teclado.
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Agregar producto',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Añade un nuevo ingrediente o insumo a tu inventario',
                  style: TextStyle(color: Colors.grey.shade600)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Nombre del producto',
                  hintText: 'Ej. Queso mozzarella',
                  prefixIcon: Icon(Icons.label_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (t) =>
                    (t == null || t.trim().isEmpty) ? 'Escribe un nombre' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoria,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in kCategorias.skip(1))
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) => setState(() => _categoria = v ?? _categoria),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidad,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Cantidad inicial',
                        border: OutlineInputBorder(),
                      ),
                      validator: _validarNumero,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _unidad,
                      decoration: const InputDecoration(
                        labelText: 'Unidad',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final u in kUnidades)
                          DropdownMenuItem(value: u, child: Text(u)),
                      ],
                      onChanged: (v) => setState(() => _unidad = v ?? _unidad),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _minimo,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Stock mínimo',
                  helperText: 'Debajo de esta cantidad se mostrará "Stock bajo"',
                  prefixIcon: Icon(Icons.warning_amber_rounded),
                  border: OutlineInputBorder(),
                ),
                validator: _validarNumero,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: kRojo,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _guardar,
                  icon: const Icon(Icons.save),
                  label: const Text('Guardar producto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

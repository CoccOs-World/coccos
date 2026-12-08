// CoccOs V2 — un dégradé linéaire dans un rectangle à coins ronds (marche 4, le relief).
// Sert au voile d'accent de la barre de la fenêtre active (160°, jusqu'à 60 % de la longueur)
// et aux tuiles d'icônes du bureau (150°, clair en haut, franchement foncé en bas).
// Les angles suivent la convention CSS : 0° vers le haut, 90° vers la droite, 180° vers le bas.
shader_type canvas_item;

uniform vec4 depart : source_color = vec4(1.0);
uniform vec4 arrivee : source_color = vec4(1.0);
uniform vec2 taille = vec2(100.0, 100.0);
uniform float angle = 180.0;
// Fraction de la longueur du dégradé où l'on atteint `arrivee` (0,6 : le voile s'arrête à 60 %).
uniform float etendue = 1.0;
uniform float rayon_haut = 0.0;
uniform float rayon_bas = 0.0;
// Un reflet d'un pixel en haut, à l'intérieur (alpha 0 : pas de reflet).
uniform vec4 reflet : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Un filet en bas (alpha 0 : pas de filet).
uniform vec4 filet : source_color = vec4(0.0);
uniform float epaisseur_filet = 0.0;

float bord(vec2 p) {
	// Distance signée au bord du rectangle arrondi (négative dedans), rayon selon le haut ou le bas.
	vec2 demi = taille * 0.5;
	vec2 q = p - demi;
	float r = q.y < 0.0 ? rayon_haut : rayon_bas;
	vec2 d = abs(q) - (demi - vec2(r));
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * taille;
	float a = radians(angle);
	vec2 sens = vec2(sin(a), -cos(a));
	float longueur = abs(taille.x * sens.x) + abs(taille.y * sens.y);
	float t = dot(p - taille * 0.5, sens) / max(longueur, 1.0) + 0.5;
	vec4 c = mix(depart, arrivee, clamp(t / max(etendue, 0.001), 0.0, 1.0));
	float d = bord(p);
	if (reflet.a > 0.0 && d > -2.0 && d <= -1.0 && p.y < taille.y * 0.5) {
		c.rgb = mix(c.rgb, reflet.rgb, reflet.a);
	}
	if (epaisseur_filet > 0.0 && p.y > taille.y - epaisseur_filet) {
		c = filet;
	}
	c.a *= clamp(0.5 - d, 0.0, 1.0);
	COLOR = c;
}

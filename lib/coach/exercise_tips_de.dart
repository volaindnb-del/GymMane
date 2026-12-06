// COACH: technique tips and common mistakes (German, "du") for every
// exercise in plan A/B, alternatives included. GymMane has no such fields,
// so they live here and are shown on the exercise detail screen.

class CoachTips {
  const CoachTips(this.tips, this.mistakes);
  final List<String> tips;
  final List<String> mistakes;
}

const Map<String, CoachTips> kCoachTipsDe = {
  '7zdxRTl': CoachTips([
    'Drück über die ganze Fußsohle, vor allem über die Fersen.',
    'Die Knie zeigen in die gleiche Richtung wie die Zehen.',
    'Unten nur so tief, wie das Becken am Polster bleibt.',
  ], [
    'Knie oben komplett durchstrecken („einrasten“).',
    'Zu tief gehen, bis sich das Becken abhebt und der untere Rücken rund wird.',
  ]),
  'yn8yg1r': CoachTips([
    'Halte die Hantel eng an der Brust, das hält dich aufrecht.',
    'Drück die Knie aktiv nach außen, über die Zehen.',
    'Fersen bleiben die ganze Zeit am Boden.',
  ], [
    'Knie fallen beim Hochkommen nach innen.',
  ]),
  'WbNq5Xu': CoachTips([
    'Schulterblätter bleiben zusammen und unten, auch beim Drücken.',
    'Griffe auf Höhe der mittleren Brust, nicht auf Halshöhe.',
    'Langsam zurück (ca. 2 s), zügig nach vorne.',
  ], [
    'Schultern rollen beim Drücken nach vorne.',
  ]),
  'SpYC0Kp': CoachTips([
    'Ellbogen etwa 45° vom Körper, nicht ganz seitlich.',
    'Hanteln unten auf Höhe der Brust, nicht der Schultern.',
    'Leg dich zum Ablegen mit den Hanteln auf den Oberschenkeln zurück.',
  ], [
    'Hanteln oben zusammenschlagen.',
    'Ellbogen zeigen ganz zur Seite, das belastet die Schulter.',
  ]),
  'wide-grip-lat-pulldown': CoachTips([
    'Stell dir vor, du ziehst mit den Ellbogen, nicht mit den Händen.',
    'Brust raus, die Stange kommt zur oberen Brust.',
    'Oben kurz die Schultern nach oben lassen, dann wieder aktiv nach unten ziehen.',
  ], [
    'Mit Schwung zurücklehnen, um mehr Gewicht zu bewegen.',
    'Stange hinter den Nacken ziehen.',
  ]),
  'coach-lat-machine': CoachTips([
    'Oberschenkel fest unter die Polster, sonst hebst du ab.',
    'Zieh die Ellbogen zu den Hüften.',
    'Unten kurz halten und die Schulterblätter zusammendrücken.',
  ], [
    'Schultern Richtung Ohren hochziehen.',
  ]),
  'nUwVh7b': CoachTips([
    'Die Bewegung kommt aus der Hüfte: Gesäß nach hinten schieben wie beim Tür-Zumachen.',
    'Hanteln gleiten nah an den Beinen entlang.',
    'Geh nur so tief, wie dein Rücken gerade bleibt. Du spürst die Dehnung hinten im Oberschenkel.',
  ], [
    'Runder Rücken, um tiefer zu kommen.',
    'Kniebeuge statt Hüftbeuge: Knie knicken stark ein.',
  ]),
  '8urJS9b': CoachTips([
    'Das Polster liegt unter dem Hüftknochen, nicht am Bauch.',
    'Oben aufhören, wenn der Körper eine gerade Linie ist.',
    'Spann oben das Gesäß an.',
  ], [
    'Oben ins Hohlkreuz überstrecken.',
  ]),
  '67n3r98': CoachTips([
    'Bauch leicht anspannen, der Rücken bleibt am Polster.',
    'Unten bis auf Schulterhöhe, nicht tiefer.',
    'Drück gleichmäßig mit beiden Armen.',
  ], [
    'Hohlkreuz beim Drücken.',
  ]),
  '3d7wHyd': CoachTips([
    'Lehne fast senkrecht, Rücken bleibt angelehnt.',
    'Unterarme bleiben senkrecht unter den Hanteln.',
    'Oben die Arme nicht ganz durchstrecken.',
  ], [
    'Hohlkreuz, um das Gewicht hochzubringen.',
  ]),
  'plank-hold': CoachTips([
    'Gesäß anspannen, das stabilisiert automatisch den unteren Rücken.',
    'Schieb den Boden mit den Unterarmen leicht von dir weg.',
    'Lieber 30 s sauber als 45 s mit Durchhängen.',
  ], [
    'Hüfte hängt durch oder steht zu hoch.',
    'Luft anhalten.',
  ]),
  'WW95auq': CoachTips([
    'Roll dich Wirbel für Wirbel ein, als wolltest du dich klein machen.',
    'Die Hüfte bleibt ruhig, nur der Oberkörper bewegt sich.',
    'Atme beim Einrollen aus.',
  ], [
    'Mit den Armen ziehen statt mit dem Bauch.',
  ]),
  'treadmill-incline-walk': CoachTips([
    'Nicht festhalten: so arbeitet dein Körper wirklich.',
    'Lieber etwas langsamer und dafür mehr Steigung.',
    'Normale, nicht zu lange Schritte.',
  ], [
    'Am Geländer festhalten und nach hinten lehnen.',
  ]),
  'elliptical': CoachTips([
    'Aufrecht bleiben, nicht über die Griffe lehnen.',
    'Arme aktiv mitarbeiten lassen.',
    'Gleichmäßiger Rhythmus statt kurzer Sprints.',
  ], [
    'Widerstand so niedrig, dass du nur „mitläufst“.',
  ]),
  'hack-squat-machine': CoachTips([
    'Füße etwas weiter vorne = mehr Gesäß, weiter hinten = mehr Oberschenkel.',
    'Rücken bleibt die ganze Zeit am Polster.',
    'Unten kurz kontrollieren, nicht abfedern.',
  ], [
    'Fersen heben ab.',
    'Knie fallen nach innen.',
  ]),
  'fUBheHs': CoachTips([
    'Zieh zuerst die Schulterblätter zusammen, dann die Arme.',
    'Oberkörper bleibt fast senkrecht, kaum Schwung.',
    'Ellbogen eng am Körper vorbei nach hinten.',
  ], [
    'Mit dem ganzen Oberkörper nach hinten reißen.',
  ]),
  '7I6LNUG': CoachTips([
    'Die Brust bleibt die ganze Zeit am Polster.',
    'Ellbogen nach hinten, als wolltest du sie in die Hosentaschen stecken.',
    'Hinten kurz halten.',
  ], [
    'Schultern hochziehen.',
  ]),
  'ns0SIbU': CoachTips([
    '30–45° Neigung reicht. Steiler wird es eine Schulterübung.',
    'Hanteln kommen zur oberen Brust.',
    'Ellbogen leicht unter den Händen, nicht ganz seitlich.',
  ], [
    'Bank zu steil eingestellt.',
  ]),
  'incline-chest-press-machine': CoachTips([
    'Schulterblätter zusammen und unten.',
    'Griffe auf Höhe der oberen Brust.',
    'Langsam zurück, zügig nach vorne.',
  ], [
    'Schultern rollen nach vorne.',
  ]),
  'C5jncD2': CoachTips([
    'Hüfte fest aufs Polster drücken.',
    'Oben kurz halten, dann langsam ablassen.',
    'Zehen leicht anziehen, das hilft beim Krafteinsatz.',
  ], [
    'Hüfte hebt ab, um mehr Gewicht zu bewegen.',
  ]),
  'seated-leg-curl': CoachTips([
    'Drehpunkt der Maschine auf Höhe der Knie einstellen.',
    'Oberschenkelpolster fest schließen.',
    'Langsam zurück, gegen das Gewicht.',
  ], [
    'Gewicht zurückschnalzen lassen.',
  ]),
  'goJ6ezq': CoachTips([
    'Führ mit dem Ellbogen, nicht mit der Hand.',
    'Nur bis Schulterhöhe heben.',
    'Leicht nach vorne lehnen und Schultern unten lassen.',
  ], [
    'Mit Schwung aus dem Oberkörper arbeiten.',
  ]),
  'DsgkuIt': CoachTips([
    'Ellbogen leicht gebeugt und immer etwas höher als die Hände.',
    'Nur bis Schulterhöhe.',
    'Lieber leichter und sauber, die Schulter ist ein kleiner Muskel.',
  ], [
    'Schultern Richtung Ohren hochziehen.',
    'Schwingen statt heben.',
  ]),
  '3ZflifB': CoachTips([
    'Die Oberarme kleben am Körper und bewegen sich nicht.',
    'Unten kurz halten und den Trizeps anspannen.',
    'Oberkörper leicht nach vorne geneigt, aber stabil.',
  ], [
    'Ellbogen wandern nach vorne, dann arbeitet die Schulter mit.',
  ]),
  'NbVPDMW': CoachTips([
    'Ellbogen bleiben seitlich am Körper.',
    'Langsam ablassen (ca. 2 s).',
    'Oben kurz anspannen, ohne die Ellbogen nach vorne zu schieben.',
  ], [
    'Schwung aus dem Rücken holen.',
  ]),
  'G08RZcQ': CoachTips([
    'Ellbogen fix an der Seite.',
    'Das Kabel hält die Spannung, also auch unten kontrolliert bleiben.',
    'Aufrecht stehen.',
  ], [
    'Zurücklehnen, um das Gewicht hochzubekommen.',
  ]),
  'stair-climber': CoachTips([
    'Aufrecht steigen, nicht auf das Geländer stützen.',
    'Ganzen Fuß aufsetzen.',
    'Tempo so wählen, dass du es die ganze Zeit halten kannst.',
  ], [
    'Mit durchgestreckten Armen am Geländer hängen.',
  ]),
  'rowing': CoachTips([
    'Beine machen die meiste Arbeit, nicht die Arme.',
    'Reihenfolge: Beine, Oberkörper, Arme. Zurück umgekehrt.',
    'Rücken bleibt gerade.',
  ], [
    'Zuerst mit den Armen ziehen.',
  ]),
  'cycling': CoachTips([
    'Sattelhöhe: Bein unten fast gestreckt.',
    'Bei den schnellen 30 s ruhig etwas mehr Widerstand.',
    'In der lockeren Minute ganz entspannt weitertreten.',
  ], [
    'Sattel zu niedrig, das belastet die Knie.',
  ]),
};

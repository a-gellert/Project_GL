"""Файлы .model и .go для Defold."""

from gl_common import path


def model_text(mesh, materials, name):
    s = 'mesh: "%s"\nname: "%s"\n' % (mesh, name)
    for k, v in materials.items():
        s += 'materials {\n  name: "%s"\n  material: "%s"\n}\n' % (k, v)
    return s


def write(rel, text):
    with open(path(*rel.split("/")), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def go_text(components):
    return "".join('components {\n  id: "%s"\n  component: "%s"\n}\n' % c for c in components)


def write_model(rel, mesh, materials):
    write(rel + ".model", model_text(mesh, materials, rel.split("/")[-1]))
    write(rel + ".go", go_text([("model", "/" + rel + ".model")]))

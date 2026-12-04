"""Tiny Flow metadata XML builder used to author the S43 flows (SCGOE-95).

Values: a str starting with '=' is an element reference; bool -> booleanValue;
int/float -> numberValue; any other str -> stringValue. None -> no value.
"""
from xml.sax.saxutils import escape

ORDER = ["assignments", "constants", "decisions", "description", "environments", "formulas",
         "interviewLabel", "label", "loops", "processType", "recordCreates", "recordLookups",
         "runInMode", "start", "status", "subflows", "textTemplates", "variables"]


def x(s):
    return escape(str(s), {'"': "&quot;", "'": "&apos;"})


def val(v, tag="value"):
    if v is None:
        return ""
    if isinstance(v, bool):
        inner = f"<booleanValue>{'true' if v else 'false'}</booleanValue>"
    elif isinstance(v, (int, float)):
        inner = f"<numberValue>{float(v)}</numberValue>"
    elif isinstance(v, str) and v.startswith("="):
        inner = f"<elementReference>{x(v[1:])}</elementReference>"
    else:
        inner = f"<stringValue>{x(v)}</stringValue>"
    return f"<{tag}>{inner}</{tag}>"


def conn(target, tag="connector"):
    return f"<{tag}><targetReference>{target}</targetReference></{tag}>" if target else ""


LOC = "<locationX>0</locationX><locationY>0</locationY>"


class Flow:
    def __init__(self, api_name, label, description):
        self.api = api_name
        self.parts = {k: [] for k in ORDER}
        self.parts["description"] = [f"<description>{x(description)}</description>"]
        self.parts["label"] = [f"<label>{x(label)}</label>"]
        self.parts["interviewLabel"] = [f"<interviewLabel>{x(label)} {{!$Flow.CurrentDateTime}}</interviewLabel>"]
        self.parts["environments"] = ["<environments>Default</environments>"]
        self.parts["processType"] = ["<processType>AutoLaunchedFlow</processType>"]
        self.parts["runInMode"] = ["<runInMode>SystemModeWithSharing</runInMode>"]
        self.parts["status"] = ["<status>Active</status>"]
        self.start_target = None

    def start(self, target):
        self.start_target = target

    def assign(self, name, items, nxt=None, label=None):
        body = "".join(
            f"<assignmentItems><assignToReference>{x(r)}</assignToReference><operator>{op}</operator>{val(v)}</assignmentItems>"
            for r, op, v in items)
        self.parts["assignments"].append(
            f"<assignments><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}{body}{conn(nxt)}</assignments>")

    def decision(self, name, rules, default, label=None, default_label="Default"):
        rs = ""
        for rname, logic, conds, target, rlabel in rules:
            cs = "".join(
                f"<conditions><leftValueReference>{x(l)}</leftValueReference><operator>{op}</operator>{val(v, 'rightValue')}</conditions>"
                for l, op, v in conds)
            rs += (f"<rules><name>{rname}</name><conditionLogic>{logic}</conditionLogic>{cs}"
                   f"{conn(target)}<label>{x(rlabel)}</label></rules>")
        self.parts["decisions"].append(
            f"<decisions><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}"
            f"{conn(default, 'defaultConnector')}<defaultConnectorLabel>{x(default_label)}</defaultConnectorLabel>{rs}</decisions>")

    def formula(self, name, dtype, expr, desc, scale=None):
        sc = f"<scale>{scale}</scale>" if scale is not None else ""
        self.parts["formulas"].append(
            f"<formulas><description>{x(desc)}</description><name>{name}</name><dataType>{dtype}</dataType>"
            f"<expression>{x(expr)}</expression>{sc}</formulas>")

    def lookup(self, name, obj, filters, fields, nxt, fault, first=True, output=None, limit=None,
               sort=None, logic="and", label=None):
        fs = "".join(f"<filters><field>{f}</field><operator>{op}</operator>{val(v)}</filters>" for f, op, v in filters)
        qf = "".join(f"<queriedFields>{f}</queriedFields>" for f in fields)
        lim = f"<limit><numberValue>{float(limit)}</numberValue></limit>" if limit else ""
        srt = f"<sortField>{sort[0]}</sortField><sortOrder>{sort[1]}</sortOrder>" if sort else ""
        out = f"<outputReference>{output}</outputReference>" if output else "<storeOutputAutomatically>true</storeOutputAutomatically>"
        gf = "<getFirstRecordOnly>true</getFirstRecordOnly>" if first else ""
        # element order follows the Metadata API schema
        self.parts["recordLookups"].append(
            f"<recordLookups><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}"
            f"<assignNullValuesIfNoRecordsFound>false</assignNullValuesIfNoRecordsFound>{conn(nxt)}{conn(fault, 'faultConnector')}"
            f"<filterLogic>{logic}</filterLogic>{fs}{gf}{lim}<object>{obj}</object>{out}{qf}{srt}</recordLookups>")

    def loop(self, name, coll, item, done, label=None):
        self.parts["loops"].append(
            f"<loops><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}"
            f"<collectionReference>{coll}</collectionReference><iterationOrder>Asc</iterationOrder>"
            f"{conn(item, 'nextValueConnector')}{conn(done, 'noMoreValuesConnector')}</loops>")

    def create(self, name, obj, inputs, nxt, fault, label=None):
        ia = "".join(f"<inputAssignments><field>{f}</field>{val(v)}</inputAssignments>" for f, v in inputs)
        self.parts["recordCreates"].append(
            f"<recordCreates><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}"
            f"{conn(nxt)}{conn(fault, 'faultConnector')}{ia}<object>{obj}</object>"
            f"<storeOutputAutomatically>true</storeOutputAutomatically></recordCreates>")

    def subflow(self, name, flow, outputs, nxt, inputs=(), label=None):
        ins = "".join(f"<inputAssignments><name>{n}</name>{val(v)}</inputAssignments>" for n, v in inputs)
        outs = "".join(f"<outputAssignments><assignToReference>{t}</assignToReference><name>{n}</name></outputAssignments>"
                       for n, t in outputs)
        self.parts["subflows"].append(
            f"<subflows><name>{name}</name><label>{x(label or name.replace('_', ' '))}</label>{LOC}"
            f"{conn(nxt)}<flowName>{flow}</flowName>{ins}{outs}</subflows>")

    def constant(self, name, dtype, value, desc):
        self.parts["constants"].append(
            f"<constants><description>{x(desc)}</description><name>{name}</name><dataType>{dtype}</dataType>{val(value)}</constants>")

    def template(self, name, text):
        self.parts["textTemplates"].append(
            f"<textTemplates><name>{name}</name><isViewedAsPlainText>true</isViewedAsPlainText><text>{x(text)}</text></textTemplates>")

    def var(self, name, dtype, inp=False, out=False, coll=False, obj=None, default=None):
        o = f"<objectType>{obj}</objectType>" if obj else ""
        d = val(default) if default is not None else ""
        self.parts["variables"].append(
            f"<variables><name>{name}</name><dataType>{dtype}</dataType><isCollection>{'true' if coll else 'false'}</isCollection>"
            f"<isInput>{'true' if inp else 'false'}</isInput><isOutput>{'true' if out else 'false'}</isOutput>{o}"
            f"{'<scale>0</scale>' if dtype == 'Number' else ''}{d}</variables>")

    def xml(self):
        self.parts["start"] = [f"<start>{LOC}{conn(self.start_target)}</start>"]
        body = "".join("".join(self.parts[k]) for k in ORDER)
        raw = ('<?xml version="1.0" encoding="UTF-8"?><Flow xmlns="http://soap.sforce.com/2006/04/metadata">'
               '<apiVersion>68.0</apiVersion><areMetricsLoggedToDataCloud>false</areMetricsLoggedToDataCloud>'
               + body + "</Flow>")
        import xml.dom.minidom
        pretty = xml.dom.minidom.parseString(raw.encode("utf-8")).toprettyxml(indent="    ", encoding="UTF-8").decode("utf-8")
        return pretty if pretty.endswith("\n") else pretty + "\n"

    def write(self, folder):
        with open(f"{folder}/{self.api}.flow-meta.xml", "w", encoding="utf-8") as fh:
            fh.write(self.xml())


def lookalike(expr):
    """L-1: replace Markdown/HTML characters with look-alikes (same chain as the existing Case flows)."""
    pairs = [("\\\\", "＼"), ("<", "‹"), (">", "›"), ("[", "［"), ("]", "］"), ("|", "｜"), ("*", "∗"),
             ("_", "＿"), ("`", "ˋ"), ("~", "∼"), ("#", "＃"), ("&", "＆")]
    out = expr
    for a, b in pairs:
        out = f'SUBSTITUTE({out}, "{a}", "{b}")'
    return out

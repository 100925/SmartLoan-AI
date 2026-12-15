"""Run python evaluation_report.py for a local synthetic model audit."""
import json
from math import sqrt


def fraction(numerator, denominator):
    return numerator / denominator if denominator else None


def wilson(correct, count):
    if not count:
        return None
    z = 1.95996398454
    p = correct / count
    scale = 1 + z ** 2 / count
    center = (p + z ** 2 / (2 * count)) / scale
    spread = z * sqrt((p * (1 - p) + z ** 2 / (4 * count)) / count) / scale
    return [max(0, center - spread), min(1, center + spread)]


def summarize(matrix):
    (tn, fp), (fn, tp) = matrix
    if any(type(x) is not int or x < 0 for x in (tn, fp, fn, tp)):
        raise ValueError("Counts must be nonnegative integers")
    size = tn + fp + fn + tp
    return {
        "samples": size,
        "positive_examples": tp + fn,
        "negative_examples": tn + fp,
        "accuracy": fraction(tp + tn, size),
        "accuracy_95_percent_wilson": wilson(tp + tn, size),
        "precision": fraction(tp, tp + fp),
        "recall": fraction(tp, tp + fn),
        "specificity": fraction(tn, tn + fp),
        "false_positive_rate": fraction(fp, tn + fp),
        "false_negative_rate": fraction(fn, tp + fn),
        "majority_class_accuracy": fraction(max(tp + fn, tn + fp), size),
    }


def report(metrics):
    models = {}
    for model in metrics["metrics"]:
        summary = summarize(model["confusion_matrix"])
        if summary["samples"] != metrics["test_records"]:
            raise ValueError("Confusion matrix does not match held-out size")
        models[model["model"]] = summary
    return {
        "scope": "Synthetic evaluation only. Null means undefined.",
        "active_model": metrics["active_model"],
        "models": models,
    }


if __name__ == "__main__":
    from model import train
    _, metrics = train()
    print(json.dumps(report(metrics), indent=2, allow_nan=False))

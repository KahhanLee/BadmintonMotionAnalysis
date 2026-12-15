import pytest

from coach.evaluate import Question, evaluate, recall_at, reciprocal_rank
from coach.retrieval import Retriever


def test_recall_counts_relevant_chunks_in_the_top_k() -> None:
    assert recall_at(["a", "b", "c"], ["a", "c"], k=2) == 0.5
    assert recall_at(["a", "b"], ["a", "b", "c"], k=2) == 1.0


def test_reciprocal_rank_uses_the_first_relevant_chunk() -> None:
    assert reciprocal_rank(["x", "a", "b"], ["a", "b"]) == 0.5
    assert reciprocal_rank(["x"], ["a"]) == 0.0


def test_scores_are_averaged_over_questions(retriever: Retriever) -> None:
    questions = [
        Question(id="1", query="fatigue", stroke_type="smash", relevant=["fatigue"]),
        Question(id="2", query="tennis", stroke_type="smash", relevant=["elbow"]),
    ]
    scores = evaluate(retriever, questions, "keyword")
    assert scores.recall == scores.hit_rate == scores.mrr == pytest.approx(0.5)

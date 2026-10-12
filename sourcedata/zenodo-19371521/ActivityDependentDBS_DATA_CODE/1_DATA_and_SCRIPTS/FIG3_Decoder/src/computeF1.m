function F1 = computeF1(CM)

    recall1 = CM(1,1)/sum(CM(1,:));
    prec1   = CM(1,1)/sum(CM(:,1));
    f1_1    = 2*recall1*prec1/(recall1+prec1);

    recall2 = CM(2,2)/sum(CM(2,:));
    prec2   = CM(2,2)/sum(CM(:,2));
    f1_2    = 2*recall2*prec2/(recall2+prec2);

    F1 = mean([f1_1 f1_2]);
end
ccc
load example_data;

%Create a gramm object, provide x (year of production) and y (fuel economy) data, color grouping data (number of cylinders) and select a subset of the data
g(1,1)=gramm('x',cars.Origin_Region,'y',cars.Horsepower,'color',cars.Cylinders,'subset',cars.Cylinders~=3 & cars.Cylinders~=5);
g(1,1).stat_boxplot();
g(1,1).set_title('stat_boxplot()');
%These functions can be called on arrays of gramm objects

g.set_names('x','Origin','y','Horsepower','color','# Cyl');

g.set_title('Visualization of Y~X relationships with X as categorical variable');


figure('Position',[100 100 800 550]);

g.draw();